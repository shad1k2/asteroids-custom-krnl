#!/usr/bin/env bash
# Collect boot.img / init_boot.img from the build output and zip them.
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
OUT="$ROOT/work/out"
DIST="$ROOT/dist"
mkdir -p "$DIST"

echo ">> searching for images in $OUT"
find "$OUT" -maxdepth 5 \( -name 'boot.img' -o -name 'init_boot.img' -o -name 'Image.gz' -o -name 'Image.gz-dtb' -o -name '*.dtb' -o -name 'vendor_boot.img' \) -print | head -40

echo ">> copy images to $DIST"
find "$OUT" -maxdepth 5 -name 'Image.gz*' -exec cp -f {} "$DIST/" \;

echo ">> dts/dtb"
if [ -d "$OUT/arch/arm64/boot/dts" ]; then
  mkdir -p "$DIST/dtb"
  find "$OUT/arch/arm64/boot/dts" -name '*.dtb' -o -name '*.dtbo' | while read -r f; do
    cp -f "$f" "$DIST/dtb/" || true
  done
fi

echo "package: done"
