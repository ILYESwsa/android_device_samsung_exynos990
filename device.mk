#
# Copyright (C) 2024 The Android Open Source Project
# Copyright (C) 2024 The TWRP Open Source Project
#
# SPDX-License-Identifier: Apache-2.0
#
# Product-side configuration for the Samsung Galaxy S20 (x1s, Exynos 990).
# Hardware and AERA_* flags live in BoardConfig.mk.

LOCAL_PATH := device/samsung/exynos990

# The prebuilt kernel/dtb/dtbo and firmware blobs are 4 KiB-page ELF files;
# Android 16 must not reject them for the 16 KiB page-size check.
PRODUCT_CHECK_PREBUILT_MAX_PAGE_SIZE := false

# Dynamic partitions (product variable - readonly if set in BoardConfig)
PRODUCT_USE_DYNAMIC_PARTITIONS := true

# API / VNDK level of the installed vendor image. Launched with Android 10
# (API 29), but the blobs under recovery/root are from the One UI 4/5
# firmware (Android 12/13, API 31) - same as the ExtremeXT decryption
# branch, which raised this to 31 so vold's FBE code paths match the
# vendor that issued the keys.
PRODUCT_SHIPPING_API_LEVEL := 31
PRODUCT_TARGET_VNDK_VERSION := 30

# Soong namespace for the tree
PRODUCT_SOONG_NAMESPACES += $(LOCAL_PATH)

# fastbootd is enabled through AERA_INCLUDE_FASTBOOTD (BoardConfig.mk) and
# compiled into the recovery binary; the android-12.1 fastbootd +
# fastboot@1.0-impl-mock packages do not exist in the AERA manifest.

# Screen
TARGET_SCREEN_WIDTH := 1440
TARGET_SCREEN_HEIGHT := 3200

# Everything under recovery/root/ (init rc files, fstab, twrp.flags, vintf
# manifests, firmware, postrecoveryboot.sh) is staged into the ramdisk by
# AERA's build/make (core/Makefile picks up $(TARGET_DEVICE_DIR)/recovery/root
# and the fstab declared by TARGET_RECOVERY_FSTAB) - no manual
# PRODUCT_COPY_FILES rules, unlike the android-12.1 tree.

$(call inherit-product, $(SRC_TARGET_DIR)/product/emulated_storage.mk)

PRODUCT_PACKAGES_ENG += \
    tzdata_twrp

# MTP by default in recovery
PRODUCT_SYSTEM_PROPERTIES += \
    ro.sys.usb.storage.type=mtp

PRODUCT_SYSTEM_DEFAULT_PROPERTIES += \
    persist.sys.usb.config=mtp
