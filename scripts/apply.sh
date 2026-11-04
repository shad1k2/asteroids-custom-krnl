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

echo ">> apply SuKISU SUSFS integration patch"
if [ -f "$SUSFS/kernel_patches/KernelSU/10_enable_susfs_for_ksu.patch" ]; then
  cp "$SUSFS/kernel_patches/KernelSU/10_enable_susfs_for_ksu.patch" "$SU/"
  (cd "$SU" && patch -p1 --forward < 10_enable_susfs_for_ksu.patch)
fi

echo ">> apply SUSFS kernel patch (6.1)"
PATCH="$SUSFS/kernel_patches/50_add_susfs_in_kernel-6.1.patch"
if [ ! -f "$PATCH" ]; then
  PATCH="$(ls "$SUSFS"/kernel_patches/50_add_susfs_in_kernel-*.patch | head -n1)"
fi
cp "$PATCH" "$KERNEL/"
(cd "$KERNEL" && patch -p1 --forward < "$(basename "$PATCH")")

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

echo "apply: done"
