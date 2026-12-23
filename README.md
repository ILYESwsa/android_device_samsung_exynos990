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

## How to build (Android 16, `twrp-16.0` branch, x1s only)

This branch keeps only the Galaxy S20 (x1s). It builds against
[TWRP-Test/platform_manifest_twrp_aosp](https://github.com/TWRP-Test/platform_manifest_twrp_aosp)
(branch `twrp-16.0`); its `twrp-default.xml` already includes `remove-minimal.xml`, so nothing
is added to `local_manifests`. The GitHub Actions workflow does exactly this on every push.

```bash
repo init -u https://github.com/TWRP-Test/platform_manifest_twrp_aosp.git -b twrp-16.0 --depth=1
repo sync -c -j8 --no-tags
git clone https://github.com/ILYESwsa/android_device_samsung_exynos990.git -b twrp-16.0 device/samsung/exynos990
. build/envsetup.sh
lunch twrp_x1s-bp2a-eng
mka recoveryimage
```

Status: bring-up, untested. The other devices (y2s, z3s, c1s, c2s, r8s) are only on the
`android-12.1` branch.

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
