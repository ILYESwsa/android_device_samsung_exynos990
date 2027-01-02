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
| Kernel | stock universal9830 4.19.87 (`stock` branch of exynos990-KernelSU-Next-SuSFS), BCM4375 `dhd` built in; prebuilt Image + dtb.img + dtbo.img (boot header v2) |
| WLAN | Broadcom BCM4375, Samsung `bcmdhd` driver (DTS node `samsung,brcm-wlan`), fw/nvram in `/vendor/etc/wifi` |
| Panel | 1440x3200 AMOLED, punch-hole |
| Partitions | non-A/B, dedicated recovery (69 MB), dynamic system/vendor/product/odm in super |
| Encryption | FBE, fscrypt v2 policies (`aes-256-xts:aes-256-cts:v2+inlinecrypt_optimized` + /metadata keydirectory). Decryption **enabled** (Teegris TEE + keymaster 4.0 blobs in ramdisk, ported from the ExtremeXT decryption branch): decrypts custom-ROM data; stock OneUI data is Knox-wrapped and cannot decrypt in third-party recoveries |

## Build

```bash
repo init -u https://github.com/AERA-Recovery/android_manifest.git -b aera-16.0 --depth=1
repo sync -c -j8 --force-sync --no-clone-bundle --no-tags
git clone -b aera-16.0-v2 https://github.com/ILYESwsa/android_device_samsung_exynos990 device/samsung/exynos990
# required by AERA_ENABLE_WLAN (bootable/recovery/aera_build.mk errors out without it)
git clone --depth=1 https://android.googlesource.com/platform/external/wpa_supplicant_8 -b android16-s2-release external/wpa_supplicant_8
export AERA_BUILD_DEVICE=x1s
source build/envsetup.sh
lunch twrp_x1s-bp2a-eng
mka adbd recoveryimage
```

Note: `AERA_DYNAMIC_SAMSUNG_FIX=1` (vendorsetup.sh) removes bash/aapt from
the ramdisk - do a clean build when switching to this branch.

Untested on hardware - treat the first images as bring-up builds.

## WLAN

Wi-Fi in recovery (AERA Wi-Fi scene), ported from the AERA pipa WLAN
bring-up but Exynos instead of Qualcomm: no CNSS/QRTR remoteproc
userspace - the x1s WLAN is a **Broadcom BCM4375** driven by Samsung's
`bcmdhd` ("dhd") kernel module, and firmware/nvram come from the mounted
`/vendor` (`/vendor/etc/wifi`: `bcmdhd_sta.bin`, `bcmdhd_apsta.bin`,
`bcmdhd_clm.blob`, `nvram_net.txt_m`).

Wired up in this tree:

- `BoardConfig.mk`: `AERA_ENABLE_WLAN := 1` (AERA Wi-Fi UI + relinked
  `wpa_supplicant`/`wpa_cli`/`dhcptool` from `external/wpa_supplicant_8`,
  which must be cloned at `-b android16-s2-release`)
- `recovery/root/init.recovery.wifi.rc`: `sys.aera.wlan.up=1` trigger,
  `vendor.exynos-wifi-sh` (driver bring-up) and `wpa_supplicant` services
- `recovery/root/system/bin/exynos_wifi_init`: mounts `/vendor` if needed,
  finds fw/nvram/CLM, writes them into the dhd module parameters
  (`/sys/module/dhd/parameters/{firmware_path,nvram_path,clm_path}`) and
  brings `wlan0` up - dhd registers `wlan0` at boot with the chip powered
  **off**, and only downloads firmware when userspace sets those paths and
  opens the interface (`dhd_open -> wl_android_wifi_on`; the driver clears
  the params again after copying them, so they are written before every
  wifi-on). IFF_UP on `wlan0` means "firmware loaded". `nvram_net.txt` is
  staged as `/tmp/wifi/nvram.txt` because the driver is built with
  `DHD_USE_SINGLE_NVRAM_FILE` (rewrites the path to `nvram.txt`).
- `recovery/root/system/bin/wpa_supplicant_wrapper`: waits for the
  `vendor.exynos-wifi-sh` oneshot to finish (or runs `exynos_wifi_init`
  itself), then waits for IFF_UP, then
  `wpa_supplicant -Dnl80211 -iwlan0 -O/tmp/recovery/sockets`
- `recovery/root/system/etc/wifi/wpa_supplicant.conf` (+ a ramdisk
  fallback staged at `recovery/root/vendor/etc/wifi/` for AERA's
  wlan.cpp config check)
- `ueventd.rc`: `firmware_directories` includes `/vendor/etc/wifi`

Kernel side: done — the prebuilt Image/dtb.img/dtbo.img now come from the
**stock universal9830 4.19.87** source (`stock` branch of
ILYESwsa/exynos990-KernelSU-Next-SuSFS: the pristine Samsung import plus
build enablers, no BakaSU/KSU code), whose stock
`exynos9830-x1slte_defconfig` builds the BCM4375 `dhd` driver built in
(=y, `bcmdhd_101_16`). No module staging is needed;
`recovery/root/system/lib/modules/` is kept only as a fallback slot (see
its README.md). The `firmware_class.path=/vendor/etc/wifi` kernel-cmdline
entry plus `ueventd.rc`'s `firmware_directories` cover any
`request_firmware()` lookups from the mounted `/vendor`.

Manual test from adb:

```sh
setprop sys.aera.wlan.up 1          # driver + supplicant come up
getprop init.svc.wpa_supplicant     # running
cat /sys/class/net/wlan0/flags      # IFF_UP (0x1) set = firmware loaded
dmesg | grep -E "exynos_wifi_init|dhd_update_fw|wl_android_wifi_on"
wpa_cli -p /tmp/recovery/sockets -i wlan0 scan
wpa_cli -p /tmp/recovery/sockets -i wlan0 scan_results
```

When reporting a WiFi problem, tap the Wi-Fi toggle *first* and export the
recovery log *afterwards* - the bring-up only logs to kmsg when it runs.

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
