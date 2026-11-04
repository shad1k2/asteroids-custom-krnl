#!/usr/bin/env bash
# Build the kernel.
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
# shellcheck disable=SC1091
source "$ROOT/config/versions.env"

KERNEL="$ROOT/work/vendor"
OUT="$ROOT/work/out"

case "$BUILD_METHOD" in
  bazel)
    echo ">> bazel build (variant $VARIANT)"
    cd "$KERNEL"
    export BUILDING_WITH_BAZEL=1
    export MSM_ARCH="$MSM_ARCH" VARIANT="$VARIANT"
    export OUT="$OUT"
    ./build_with_bazel.py
    ;;
  make)
    echo ">> make build (variant $VARIANT)"
    cd "$KERNEL"
    export MSM_ARCH="$MSM_ARCH" VARIANT="$VARIANT"
    export OUT="$OUT"
    ./build.sh
    ;;
  *)
    echo "unknown BUILD_METHOD=$BUILD_METHOD" >&2; exit 1 ;;
esac

echo "build: done"
