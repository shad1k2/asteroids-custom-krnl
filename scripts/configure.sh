#!/usr/bin/env bash
# Generate .config from the vendor defconfig fragments + our kernel.config.
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
# shellcheck disable=SC1091
source "$ROOT/config/versions.env"

KERNEL="$ROOT/work/vendor"
OUT="$ROOT/work/out"
mkdir -p "$OUT"

cd "$KERNEL"
FRAGS=(arch/arm64/configs/gki_defconfig)
for f in arch/arm64/configs/consolidate.fragment \
         arch/arm64/configs/vendor/${MSM_ARCH}_GKI.config \
         arch/arm64/configs/vendor/${MSM_ARCH}_consolidate.config \
         arch/arm64/configs/vendor/Asteroids.config; do
  [ -f "$f" ] && FRAGS+=("$f")
done
FRAGS+=("$ROOT/config/kernel.config")

echo ">> merging: ${FRAGS[*]}"
KCONFIG_CONFIG="$OUT/.config" scripts/kconfig/merge_config.sh -m -r -y "${FRAGS[@]}"

echo ">> resolving dependencies (olddefconfig)"
make -C "$KERNEL" O="$OUT" ARCH=arm64 olddefconfig

echo ">> enabled options:"
grep -E '^CONFIG_(KSU|KPM|KSU_SUSFS[^=]*)=' "$OUT/.config" || true

echo "configure: done"
