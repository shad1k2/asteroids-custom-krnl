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
    git clone --filter=blob:none --no-checkout "$repo" "$dir"
  fi
  git -C "$dir" fetch --depth=1 origin "$branch" || git -C "$dir" fetch origin
  if [ -n "$sha" ]; then
    git -C "$dir" checkout -f "$sha"
  else
    git -C "$dir" checkout -f "origin/$branch"
    sha="$(git -C "$dir" rev-parse HEAD)"
    echo ">> $dir pinned to $sha (add it to config/versions.env to freeze)"
  fi
  echo ">> $dir @ $(git -C "$dir" rev-parse HEAD)"
}

clone_at "$VENDOR_REPO" "$VENDOR_BRANCH" "$VENDOR_SHA" vendor
clone_at "$MSM_KERNEL_REPO" "$MSM_KERNEL_BRANCH" "$MSM_KERNEL_SHA" msm-kernel
clone_at "$SUKISU_REPO" "$SUKISU_BRANCH" "$SUKISU_SHA" KernelSU
clone_at "$SUSFS_REPO" "$SUSFS_BRANCH" "$SUSFS_SHA" susfs4ksu

echo "fetch: done"
