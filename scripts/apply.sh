#!/usr/bin/env bash
# Apply SuKISU, SUSFS and our own patches onto the vendor tree.
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
# shellcheck disable=SC1091
source "$ROOT/config/versions.env"

KERNEL="$ROOT/work/vendor"
SU="$ROOT/work/KernelSU"
SUSFS="$ROOT/work/susfs4ksu"

echo ">> setup SuKISU (branch $SUKISU_BRANCH)"
cd "$KERNEL"
curl -LSs "https://raw.githubusercontent.com/SukiSU-Ultra/SukiSU-Ultra/$SUKISU_BRANCH/kernel/setup.sh" | bash -s "$SUKISU_BRANCH"

echo ">> verify SukiSU already carries the SUSFS integration"
if ! grep -q '^config KSU_SUSFS$' "$SU/kernel/Kconfig" ||
   ! grep -rq 'susfs_add_sus_path' "$SU/kernel" --include='*.c'; then
  echo "ERROR: $SUKISU_BRANCH does not contain native SUSFS support;" >&2
  echo "       the old 10_enable_susfs_for_ksu.patch would be needed, but it" >&2
  echo "       does not apply to this SukiSU revision." >&2
  exit 1
fi
# Do NOT apply susfs4ksu/kernel_patches/KernelSU/10_enable_susfs_for_ksu.patch:
# it targets an older KernelSU layout and conflicts with this SukiSU revision,
# which already has all of those hooks.

echo ">> apply SUSFS kernel patch (gki-android14-6.1)"
PATCH="$SUSFS/kernel_patches/50_add_susfs_in_gki-android14-6.1.patch"
if [ ! -f "$PATCH" ]; then
  PATCH="$(ls "$SUSFS"/kernel_patches/50_add_susfs_in_*.patch | head -n1)"
fi
cp "$PATCH" "$KERNEL/"
set +e
(cd "$KERNEL" && patch -p1 --forward < "$(basename "$PATCH")")
PATCH_RC=$?
set -e
if [ "$PATCH_RC" -ne 0 ]; then
  # The Nothing tree has a slightly different include block in fs/namespace.c;
  # patches/01_susfs_namespace_includes.patch handles exactly that one hunk.
  REJECTS="$(cd "$KERNEL" && find . -name '*.rej' -printf '%P\n' | sort | tr '\n' ' ')"
  if [ "$REJECTS" != "./fs/namespace.c.rej " ] && [ "$REJECTS" != "fs/namespace.c.rej " ]; then
    echo "ERROR: unexpected SUSFS patch rejects: $REJECTS" >&2
    exit 1
  fi
  echo ">> known fs/namespace.c include hunk rejected; our patch will fix it"
fi

echo ">> copy SUSFS fs/ and include/linux/ overrides"
if [ -d "$SUSFS/kernel_patches/fs" ]; then
  cp -f "$SUSFS"/kernel_patches/fs/* "$KERNEL/fs/"
fi
if [ -d "$SUSFS/kernel_patches/include/linux" ]; then
  cp -f "$SUSFS"/kernel_patches/include/linux/* "$KERNEL/include/linux/"
fi

echo ">> GKI protected exports must be removed or Wi-Fi modules break"
rm -f "$KERNEL/android/abi_gki_protected_exports_aarch64"
rm -f "$KERNEL/android/abi_gki_protected_exports_x86_64"

echo ">> our own patches"
if compgen -G "$ROOT/patches/*.patch" > /dev/null; then
  for p in "$ROOT"/patches/*.patch; do
    echo "   applying $(basename "$p")"
    (cd "$KERNEL" && patch -p1 --forward < "$p")
  done
else
  echo "   (none yet)"
fi

# build.config.msm.gki defines apply_defconfig_fragment() and calls it for the
# vendor fragments; our line is appended after that file is sourced, so our
# options end up in the generated defconfig along with theirs.
echo ">> wire config/kernel.config into the build"
FRAGMENT="$ROOT/config/kernel.config"
if ! grep -qF "$FRAGMENT" "$KERNEL/build.config.msm.anorak"; then
  printf '\n# asteroids: our KSU/KPM/SUSFS config fragment\napply_defconfig_fragment "%s"\n' \
    "$FRAGMENT" >> "$KERNEL/build.config.msm.anorak"
fi

echo "apply: done"
