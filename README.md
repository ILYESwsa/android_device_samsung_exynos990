# AERA Recovery tree: Samsung Galaxy S20 (x1s, Exynos 990), branch `aera-16.0-v2`

Android 16 (AERA) recovery tree for the Galaxy S20, restructured from the
android-12.1 tree to the AERA layout (modeled on the official
[AERA infiniti](https://github.com/AERA-Recovery/android_device_oneplus_infiniti-AERA)
and
[AERA lighthouse](https://github.com/AERA-Recovery/android_device_oppo_lighthouse-AERA)
trees and the community selene/marie trees). This branch replaces the first
`aera-16.0` attempt, which kept the android-12.1 tree structure and only
renamed the build flags.

## What changed vs the first aera-16.0 attempt

- **Ramdisk budget fixed**: the first build (ci-logs run 51415274079)
  produced a 70,201,344-byte recovery.img against the 68,939,776-byte
  budget (recovery partition 69,009,408 bytes minus AVB/header overhead)
  and failed at the size check. The 36 MB prebuilt kernel cannot shrink,
  so `AERA_USE_EXTREME_COMPRESSION := 1` now packs the recovery runtime
  into `aera-runtime.tar.xz` inside the ramdisk (early init unpacks it in
  RAM; the outer gzip compression the bootloader sees is unchanged). Same
  mechanism as the booted CPH1989 AERA image.
- **fstab relocated** to `recovery/root/system/etc/recovery.fstab`
  (AERA layout, installed as `/system/etc/recovery.fstab`); old root-level
  fstab removed.
- **BoardConfig.mk fully restructured**: all `AERA_*` device configuration
  lives in BoardConfig.mk (verified against
  `bootable/recovery/aera_config.mk`'s public name map), boot-control
  relink closure added, `AERA_INCLUDE_FASTBOOTD`, status metrics for the
  1440x3200 panel.
- **device.mk**: product-side config only. The 12.1 manual
  `find-copy-subdir-files` ramdisk copy is gone (AERA's build/make stages
  `recovery/root/` itself); the 12.1 `fastbootd` +
  `android.hardware.fastboot@1.0-impl-mock` packages are gone
  (AERA compiles fastbootd into the recovery binary).
- **twrp_x1s.mk**: explicit product identity (replaces the 12.1
  auto-derived `CUSTOM_VENDOR`/`PRODUCT_RELEASE_NAME` variables).
- **vendorsetup.sh**: settings root moved to `/cache/recovery` (readable
  before /data decrypts), plus the standard AERA environment.

`local_manifests/aera-gpu.xml` (GPU PR pins) and the generic UI patch from
the first attempt are intentionally **not** carried over, per the porting
instructions.

## Device info

| | |
|---|---|
| SoC | Samsung Exynos 990 |
| Panel | 1440x3200 AMOLED, punch-hole |
| Kernel | prebuilt Image + dtb.img + dtbo.img (boot header v2) |
| Partitions | non-A/B, dedicated recovery (69 MB), dynamic system/vendor/product/odm in super |
| Encryption | FBE, fscrypt v2 policies (`aes-256-xts:aes-256-cts:v2+inlinecrypt_optimized` + /metadata keydirectory). Decryption **enabled** (Teegris TEE + keymaster 4.0 blobs in ramdisk, ported from the ExtremeXT decryption branch): decrypts custom-ROM data; stock OneUI data is Knox-wrapped and cannot decrypt in third-party recoveries |

## Build

```bash
repo init -u https://github.com/AERA-Recovery/android_manifest.git -b aera-16.0 --depth=1
repo sync -c -j8 --force-sync --no-clone-bundle --no-tags
git clone -b aera-16.0-v2 https://github.com/ILYESwsa/android_device_samsung_exynos990 device/samsung/exynos990
export AERA_BUILD_DEVICE=x1s
source build/envsetup.sh
lunch twrp_x1s-bp2a-eng
mka adbd recoveryimage
```

Note: `AERA_DYNAMIC_SAMSUNG_FIX=1` (vendorsetup.sh) removes bash/aapt from
the ramdisk - do a clean build when switching to this branch.

Untested on hardware - treat the first images as bring-up builds.

## Credits

- ExtremeXT - exynos990 android-12.1 tree and kernel
- Android-Artisan - android-12.1 tree maintenance
- ILYESwsa - aera-16.0 port
- AERA Recovery team, TWRP team, OrangeFox team

## Copyright

```
#
# Copyright (C) 2024 The TWRP Open Source Project
#
# Licensed under the Apache License, Version 2.0 (the "License");
# you may not use this file except in compliance with the License.
# You may obtain a copy of the License at
#
#      http://www.apache.org/licenses/LICENSE-2.0
#
```
