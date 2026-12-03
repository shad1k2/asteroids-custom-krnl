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
# Pure GKI: vendor drivers stay in stock vendor_dlkm. Merging vendor fragments
# bakes Qualcomm drivers into Image and conflicts with the stock modules.
FRAGS=(arch/arm64/configs/gki_defconfig "$ROOT/config/kernel.config")

echo ">> merging: ${FRAGS[*]}"
KCONFIG_CONFIG="$OUT/.config" scripts/kconfig/merge_config.sh -m -r -y "${FRAGS[@]}"

echo ">> resolving dependencies (olddefconfig)"
make -C "$KERNEL" O="$OUT" ARCH=arm64 olddefconfig

echo ">> enabled options:"
grep -E '^CONFIG_(KSU|KPM|KSU_SUSFS[^=]*)=' "$OUT/.config" || true

echo "configure: done"
