# asteroids-custom-krnl

Custom kernel for Nothing Phone (3a) Pro — codename **asteroids**, platform **anorak**,
board **volcano**, SoC SM7635, kernel **6.1.172-android14-11** (KMI `android14-6.1`).

Built with GitHub Actions. Stack: stock Nothing kernel tree + SuKISU Ultra (`builtin`) +
SUSFS (`gki-android14-6.1`) + `CONFIG_KPM`.

## Status

| Step | State |
|---|---|
| Vendor tree, clean build | work in progress |
| + SuKISU builtin | pending |
| + SUSFS | pending |
| + own patches (Essential Key -> KEYCODE_CAMERA) | planned |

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
