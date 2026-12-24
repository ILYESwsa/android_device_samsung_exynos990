#
# Copyright (C) 2024 The Android Open Source Project
# Copyright (C) 2024 The TWRP Open Source Project
#
# SPDX-License-Identifier: Apache-2.0
#
# AERA product for the Samsung Galaxy S20 (x1s, Exynos 990).
# Lunch: twrp_x1s-bp2a-eng (the twrp_ prefix is only the build-system name,
# like the official AERA reference trees).

$(call inherit-product, $(SRC_TARGET_DIR)/product/base.mk)
$(call inherit-product, $(SRC_TARGET_DIR)/product/core_64_bit_only.mk)
$(call inherit-product, $(SRC_TARGET_DIR)/product/emulated_storage.mk)

# Common recovery configuration
$(call inherit-product, vendor/twrp/config/common.mk)

# x1s/device.mk forwards to the common-tree device.mk with a LITERAL path:
# it is parsed during the product pass, where DEVICE_PATH (a BoardConfig
# variable) is not defined yet. Attempt 1 accidentally worked because its
# product file defined DEVICE_PATH itself; losing that definition made the
# forwarder expand to /device.mk and killed lunch (ci-logs run 51456280088).
# A defensive copy of the definition is kept for any other product-pass use.
DEVICE_PATH := device/samsung/exynos990
$(call inherit-product, device/samsung/exynos990/x1s/device.mk)

PRODUCT_DEVICE := x1s
PRODUCT_NAME := twrp_x1s
PRODUCT_BRAND := samsung
PRODUCT_MODEL := SM-G981B
PRODUCT_MANUFACTURER := samsung
PRODUCT_PLATFORM := exynos990

# Stock firmware fingerprint (One UI 4, Android 12)
PRODUCT_BUILD_PROP_OVERRIDES += \
    PRIVATE_BUILD_DESC="x1sxxx-user 12 SP1A.210812.016 G981BXXUFGVHK release-keys"

BUILD_FINGERPRINT := samsung/x1sxxx/x1s:12/SP1A.210812.016/G981BXXUFGVHK:user/release-keys
