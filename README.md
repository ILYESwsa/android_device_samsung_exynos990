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
| WLAN | Broadcom BCM4375, Samsung `bcmdhd` driver (DTS node `samsung,brcm-wlan`), fw/nvram in `/vendor/firmware` (fallback copy in the ramdisk's `/lib/firmware`) |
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
`bcmdhd` ("dhd") kernel module (built into the stock kernel).

Samsung stores the blobs in **`/vendor/firmware`** with the module
suffix already in the name: `bcmdhd_sta.bin_b1`, `bcmdhd_clm.blob` and
one `nvram.txt_<module>` per WiFi module variant
(`nvram.txt_CS01_semco_b1`, `nvram.txt_1rh_es43_b1`, ...). The driver
reads the module's CIS from the chip OTP (`dhd_custom_cis.c`,
`bcm4375_naming_table`) and appends those suffixes **itself**, so
userspace only passes the bare base names through the dhd module
parameters:

```
printf '%s' bcmdhd_sta.bin  > /sys/module/dhd/parameters/firmware_path
printf '%s' nvram.txt       > /sys/module/dhd/parameters/nvram_path
printf '%s' bcmdhd_clm.blob > /sys/module/dhd/parameters/clm_path
ip link set wlan0 up      # dhd_open() -> wl_android_wifi_on(): downloads
                          # bcmdhd_sta.bin_b1 + nvram.txt_<module>
```

Use `printf`, not `echo`: the parameters keep a trailing newline, and the
driver only strips it from `firmware_path`/`nvram_path`. A `clm_path` of
`"bcmdhd_clm.blob\n"` is not found and the driver aborts with
`CLM set failed. Abort initialization.`

The kernel is built with `DHD_LINUX_STD_FW_API`, i.e. the files are read
through `request_firmware()`: the names must stay bare and the firmware
loader resolves them via `firmware_class.path` (set at runtime by the
script), `/lib/firmware` (symlinks) or the ueventd fallback
(`firmware_directories` in `ueventd.rc` includes `/vendor/firmware/`).
IFF_UP on `wlan0` means "firmware loaded"; a failed download makes the
`ip link set wlan0 up` fail.

Wired up in this tree:

- `BoardConfig.mk`: `AERA_ENABLE_WLAN := 1` (AERA Wi-Fi UI + relinked
  `wpa_supplicant`/`wpa_cli`/`dhcptool` from `external/wpa_supplicant_8`,
  which must be cloned at `-b android16-s2-release`)
- `recovery/root/init.recovery.wifi.rc`: `sys.aera.wlan.up=1` trigger,
  `vendor.exynos-wifi-sh` (driver bring-up) and `wpa_supplicant` services
- `recovery/root/system/bin/exynos_wifi_init`: finds the firmware directory
  (`/vendor/firmware` or `/vendor/etc/wifi` when AERA has mounted the real
  vendor, `/odm`, `/system/etc/wifi`, otherwise the ramdisk `/lib/firmware`),
  points the kernel firmware loader at it, writes the base names (without a
  trailing newline) into the dhd module parameters and brings `wlan0` up.
  It does not mount `/vendor` itself: the ramdisk `/vendor` carries AERA's
  decryption blobs and the bundled firmware is identical to the stock
  SM-G980F files. It logs to kmsg and to `/tmp/recovery/aera-wifi.log` (+ the
  recovery log), including the driver's own "firmware path=... nvram
  path=..." line and, on failure, the driver's kernel log.
- `recovery/root/system/bin/wpa_supplicant_wrapper`: waits for the
  `vendor.exynos-wifi-sh` oneshot to finish (or runs `exynos_wifi_init`
  itself), then waits for IFF_UP, then
  `wpa_supplicant -Dnl80211 -iwlan0 -O/tmp/recovery/sockets`
- `recovery/root/lib/firmware/`: fallback copy of the BCM4375 blobs
  (`bcmdhd_sta.bin_b1`, `bcmdhd_clm.blob`, the `nvram.txt_*` set taken
  from the x1s vendor tree) for ROMs whose vendor image carries none;
  `/lib/firmware` is a default search path of the kernel firmware loader.
  Byte-identical to the stock SM-G980F (G980F) vendor blobs; the phone's
  own `/vendor/firmware` is used when it is mounted.
- `recovery/root/system/etc/wifi/wpa_supplicant.conf` (+ a ramdisk
  fallback staged at `recovery/root/vendor/etc/wifi/` for AERA's
  wlan.cpp config check)
- `patches/wlan-secureclock-dep.patch`: staged into AERA's `aera_build.mk`
  by CI (like the screen-lock patch). `AERA_ENABLE_WLAN` relinks
  `wpa_supplicant` against `android.hardware.security.keymint-V1-ndk.so`
  but did not stage its dependency
  `android.hardware.security.secureclock-V1-ndk.so`; without it the
  linker refuses to start the supplicant ("CANNOT LINK EXECUTABLE").
- `ueventd.rc`: `firmware_directories` includes `/vendor/firmware/` and
  `/vendor/etc/wifi/`

Kernel side: done — the prebuilt Image/dtb.img/dtbo.img now come from the
**stock universal9830 4.19.87** source (`stock` branch of
ILYESwsa/exynos990-KernelSU-Next-SuSFS: the pristine Samsung import plus
build enablers, no BakaSU/KSU code), whose stock
`exynos9830-x1slte_defconfig` builds the BCM4375 `dhd` driver built in
(=y, `bcmdhd_101_16`). No module staging is needed;
`recovery/root/system/lib/modules/` is kept only as a fallback slot (see
its README.md).

Manual test from adb:

```sh
setprop sys.aera.wlan.up 1          # driver + supplicant come up
cat /tmp/recovery/aera-wifi.log     # what the bring-up did and loaded
getprop init.svc.wpa_supplicant     # running
cat /sys/class/net/wlan0/flags      # IFF_UP (0x1) set = firmware loaded
dmesg | grep -E "dhd_bus_download_firmware|Firmware up|exynos_wifi_init"
wpa_cli -p /tmp/recovery/sockets -i wlan0 scan
wpa_cli -p /tmp/recovery/sockets -i wlan0 scan_results
```

When reporting a WiFi problem, tap the Wi-Fi toggle *first* and export the
log *afterwards* - the bring-up trace is appended to the recovery log only
when it runs.

Nothing in the Wi-Fi bring-up writes to `efs`, `/data` or the vendor
partition: the script only writes sysfs attributes (RAM), `/lib/firmware`
symlinks in the ramdisk and log files. (The Broadcom "nvram" is a WiFi
chip calibration text file read from `/vendor`; it is unrelated to the
phone's EFS/IMEI storage.)

## GPU rendering (opt-in)

The stock kernel has no DRM, so AERA normally renders in software on fbdev
(`Using fbdev graphics` in the log) - the UI works, it just is not
accelerated. A Mali GPU backend exists as an **opt-in**:

- `recovery/root/system/bin/s20-gpu-launch.sh`: mounts the phone's own vendor+system
  read-only from `super` (loop mounts over the LP extents - nothing on the
  real partitions is written), resolves the ROM's Mali stack
  (`vendor/lib64/egl/libGLES_mali.so`, `vendor/lib64/hw/gralloc.exynos990.so`,
  `vendor/lib64/hw/hwcomposer.exynos990.so`, with name variants tolerated),
  stages it into `/gpu/lib64` and points AERA at it via the `ro.aera.gpu.*`
  properties. SELinux is switched to Permissive for the loop mounts
  (same as the selene reference).
- CI swaps in the AERA Mali backend (multi-vendor GpuRenderer + HWC2
  composer, `b4819c0` from apkreader's mali-testing, mirrored to
  ILYESwsa/android_bootable_recovery branch `aera-16.0-mali`) and applies
  the six `patches/mali/*.patch` fixes on top (never dlclose the composer,
  register all HWC callbacks, dma-buf scanout import, screenshot support,
  CPU readback fallback, and x1s staging at renderer time).
- The staging script is invoked from `GpuRenderer::Initialize`
  (0006-stage-the-mali-stack-at-renderer-time.patch), NOT from an init
  trigger: on this Samsung the recovery binary itself creates the
  `/dev/block/by-name` symlinks and mounts `/cache` only after init has
  finished, so a post-fs hook runs before the opt-in flag is even visible
  (first test boot: "mount ... No such file or directory / GPU not
  requested", with the renderer started 6 ms later).

Enable it for one boot:

```sh
adb shell touch /cache/recovery/aera-gpu
adb shell reboot recovery
```

The flag is consumed at boot (one-shot): if the GPU path crashes the
recovery, the next boot falls back to software rendering automatically.
While GPU rendering is active, screenshots come from the composer client
target instead of minui's canvas.

The staging trace is in kmsg (`aera-gpu:` lines - the Diagnostics zip's
kernel.log), in `/tmp/aera-gpu-boot.log` and in the recovery log
(`[gpu]` lines). Kernel prerequisite: `/dev/mali0` must exist (the stock
kernel builds the Valhall r38p1 driver in).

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
