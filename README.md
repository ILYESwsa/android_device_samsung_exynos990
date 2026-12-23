# TWRP Device Tree for Samsung Galaxy devices with Exynos 990

## Device specifications

| Branding Name                          | Model Number          | Internal Codename   |
| :------------------------------------- | :-------------------- | :------------------ |
| Samsung Galaxy S20 (4G/5G)             | SM-G980F / SM-G981B   | x1s                 |
| Samsung Galaxy S20+ (4G/5G)            | SM-G985F / SM-G986B   | y2s                 |
| Samsung Galaxy S20 Ultra (5G)          | SM-G988B              | z3s                 |
| Samsung Galaxy S20 FE (4G)             | SM-G780F              | r8s                 |
| Samsung Galaxy Note20 (4G/5G)          | SM-N980F / SM-N981B   | c1s                 |
| Samsung Galaxy Note20 Ultra (4G/5G)    | SM-N985F / SM-N986B   | c2s                 |

## Kernel source 

Available at [https://github.com/ExtremeXT/990_upstream_v2/](https://github.com/ExtremeXT/990_upstream_v2)

* Note: The kernel has been compiled with the --recovery flag set to y.

## Bugs

- /data decryption (no TW_INCLUDE_CRYPTO flags are set; unchanged from android-12.1)

## How to build (AERA Recovery, Android 16, `aera-16.0` branch, x1s only)

This branch keeps only the Galaxy S20 (x1s) and builds AERA Recovery
(`AERA-Recovery/android_manifest`, branch `aera-16.0`). `local_manifests/aera-gpu.xml` pins
`bootable/recovery` to the `ILYESwsa/android_bootable_recovery` `aera-16.0-gpu` branch (upstream tip
plus the multi-vendor GPU renderer incl. ARM Mali, and the no-KGSL browser fallback); the GitHub Actions
workflow does this on every push. The TWRP-Test build of the same tree is the `twrp-16.0` branch.

```bash
export AERA_BUILD_DEVICE=x1s        # BEFORE sourcing envsetup
repo init -u https://github.com/AERA-Recovery/android_manifest.git -b aera-16.0 --depth=1
git clone https://github.com/ILYESwsa/android_device_samsung_exynos990.git -b aera-16.0 device/samsung/exynos990
mkdir -p .repo/local_manifests && cp device/samsung/exynos990/local_manifests/*.xml .repo/local_manifests/
repo sync -c -j8 --no-tags
. build/envsetup.sh
lunch twrp_x1s-bp2a-eng
mka recoveryimage
```

Device settings use AERA's public `AERA_*` names (raw `TW_*` only where AERA has none).
`vendorsetup.sh` sets `AERA_DYNAMIC_SAMSUNG_FIX=1` (Exynos dynamic-partition workaround; needs a clean build).

Status: bring-up, untested. `/data` decryption is not enabled (unchanged from android-12.1).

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
# Unless required by applicable law or agreed to in writing, software
# distributed under the License is distributed on an "AS IS" BASIS,
# WITHOUT WARRANTIES OR CONDITIONS OF ANY KIND, either express or implied.
# See the License for the specific language governing permissions and
# limitations under the License.
#
```
