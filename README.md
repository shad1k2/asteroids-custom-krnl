# asteroids-custom-krnl

Custom kernel for Nothing Phone (3a) Pro — codename **asteroids**, platform **anorak**,
board **volcano**, SoC SM7635, kernel **6.1.157** (KMI `android14-6.1`).
Base: `NothingOSS/android_kernel_msm-6.1_nothing_sm7635` @ `sm7635/b/mr` (Nothing OS 4.1)
plus ACK `android14-6.1-2025-12`. Nothing OS 5 (Android 17) kernel sources were not
published as of 2026-11-28.

Built with GitHub Actions. Stack: stock Nothing kernel tree + SuKISU Ultra (`builtin`) +
SUSFS (`gki-android14-6.1`) + `CONFIG_KPM`.

## Status

| Step | State |
|---|---|
| Vendor tree, clean build | work in progress |
| + SuKISU builtin | wired via `kernel/setup.sh` |
| + SUSFS | patch + fs/include overrides applied |
| + own patches (Essential Key -> KEYCODE_CAMERA) | planned |

Build runs on GitHub Actions with `make` + clang-17. The vendor tree does not
publish the bazel/kleaf tooling, so `BUILD_METHOD=make` is used; artifacts are
`Image.gz` and dtbs, not a complete `boot.img`.

To make a flashable boot image from a stock GKI `boot.img` (v4, empty generic
ramdisk, ramdisk lives in `init_boot.img`):

```
python3 scripts/repack_boot.py stock_boot.img Image.gz boot-asteroids.img
fastboot flash boot_a boot-asteroids.img
fastboot flash boot_b boot-asteroids.img
```

Keep the stock `vendor_boot.img` and `init_boot.img` for the first boot;
patch `init_boot.img` with the SukiSU manager afterwards for root.

## Layout

```
config/versions.env   pinned SHAs for every upstream source
config/kernel.config  KSU / KPM / SUSFS config fragment
scripts/fetch.sh      clone everything, verify SHAs
scripts/apply.sh      apply SuKISU, SUSFS and our patches
scripts/build.sh      build
scripts/package.sh    boot.img / init_boot.img / AnyKernel3 zip
patches/              our own patches, applied last
```

## Known unknowns

* The upstream build is **Bazel** based (`build_with_bazel.py`, `bazel.WORKSPACE`).
  `config/versions.env` -> `BUILD_METHOD` selects between `bazel` and `make`.
* The vendor `build.config.msm.anorak` sources `${ROOT_DIR}/msm-kernel/build.config.common`,
  so a second checkout (`kernel/common`) is required next to the kernel tree.
* Exact `CONFIG_KSU_SUSFS_*` option names must be checked against the pinned SUSFS
  commit's `Kconfig` — they change between releases.

## Flashing

Unlocked bootloader. Flash `boot.img` and `init_boot.img` from the release artifacts.
Keep stock images from nothingarchive.tech around for rollback.
