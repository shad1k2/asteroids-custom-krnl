#!/usr/bin/env bash
# Build the kernel.
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
# shellcheck disable=SC1091
source "$ROOT/config/versions.env"

KERNEL="$ROOT/work/vendor"
OUT="$ROOT/work/out"

case "$BUILD_METHOD" in
  make)
    echo ">> make build (variant $VARIANT)"
    # scripts/setlocalversion appends '+' when LOCALVERSION is unset; we need
    # the exact stock release string for vendor_dlkm vermagic.
    export LOCALVERSION=
    # Pass tools on the command line: the kernel Makefile overrides env vars
    # when LLVM=1 is set (kconfig then looks for plain "ld.lld").
    make -C "$KERNEL" O="$OUT" ARCH=arm64 LLVM=1 LLVM_IAS=1 \
      CC=clang-17 LD=ld.lld-17 AR=llvm-ar-17 NM=llvm-nm-17 \
      OBJCOPY=llvm-objcopy-17 OBJDUMP=llvm-objdump-17 STRIP=llvm-strip-17 \
      KCFLAGS="-Wno-error=frame-larger-than" \
      dtstree=arch/arm64/boot/dts/vendor \
      -j"$(nproc)" Image.gz dtbs
    ;;
  bazel)
    echo "ERROR: the published Nothing tree lacks the kleaf/nt_kleaf build" >&2
    echo "       tooling, so BUILD_METHOD=bazel is not usable here; use make." >&2
    exit 1
    ;;
  *)
    echo "unknown BUILD_METHOD=$BUILD_METHOD" >&2; exit 1 ;;
esac

echo "build: done"
