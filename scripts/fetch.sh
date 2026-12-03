#!/usr/bin/env bash
# Clone every upstream source and check it out at the pinned SHA.
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
# shellcheck disable=SC1091
source "$ROOT/config/versions.env"

mkdir -p "$ROOT/work"
cd "$ROOT/work"

clone_at() {
  local repo="$1" branch="$2" sha="$3" dir="$4"
  if [ ! -d "$dir/.git" ]; then
    echo ">> cloning $repo ($branch)"
    # A plain shallow clone is more reliable than --filter=blob:none here:
    # the pinned commit's tree is fetched in one shot, no promisor lookups.
    git clone --depth=1 --branch "$branch" "$repo" "$dir"
  fi
  local head
  head="$(git -C "$dir" rev-parse HEAD)"
  if [ -n "$sha" ] && [ "$head" != "$sha" ]; then
    echo ">> $dir at $head, fetching pinned $sha"
    git -C "$dir" fetch --depth=1 origin "$sha" || git -C "$dir" fetch origin
    git -C "$dir" checkout -f "$sha"
  elif [ -z "$sha" ]; then
    echo ">> $dir pinned to $head (add it to config/versions.env to freeze)"
  fi
  echo ">> $dir @ $(git -C "$dir" rev-parse HEAD)"
}

if [ -n "${VENDOR_ARCHIVE:-}" ]; then
  if [ ! -f "$ROOT/work/vendor/Makefile" ]; then
    echo ">> downloading $VENDOR_ARCHIVE"
    mkdir -p "$ROOT/work/vendor"
    curl -sSL --retry 5 --retry-all-errors "$VENDOR_ARCHIVE" | tar -xz -C "$ROOT/work/vendor"
  fi
  echo ">> vendor @ $(grep -E '^(VERSION|PATCHLEVEL|SUBLEVEL)' "$ROOT/work/vendor/Makefile" | tr '\n' '.')"
else
  clone_at "$VENDOR_REPO" "$VENDOR_BRANCH" "$VENDOR_SHA" vendor
fi
if [ -n "$MSM_KERNEL_REPO" ] && [ "$BUILD_METHOD" = bazel ]; then
  clone_at "$MSM_KERNEL_REPO" "$MSM_KERNEL_BRANCH" "$MSM_KERNEL_SHA" msm-kernel
else
  echo ">> skipping msm-kernel (not part of the make build)"
fi
clone_at "$SUKISU_REPO" "$SUKISU_BRANCH" "$SUKISU_SHA" KernelSU
clone_at "$SUSFS_REPO" "$SUSFS_BRANCH" "$SUSFS_SHA" susfs4ksu

echo "fetch: done"
