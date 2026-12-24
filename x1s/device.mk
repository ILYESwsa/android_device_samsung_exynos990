#
# Copyright (C) 2024 The Android Open Source Project
# Copyright (C) 2024 The TWRP Open Source Project
#
# SPDX-License-Identifier: Apache-2.0
#
# Per-device product forwarder. Literal path on purpose: this file is parsed
# in the product pass, where the BoardConfig-only DEVICE_PATH variable does
# not exist (attempt 1 defined it in the product file; that definition is
# now kept in twrp_x1s.mk instead).

$(call inherit-product, device/samsung/exynos990/device.mk)

# Screen
TARGET_SCREEN_WIDTH := 1440
TARGET_SCREEN_HEIGHT := 3200
