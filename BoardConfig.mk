#
# Copyright (C) 2024 The Android Open Source Project
# Copyright (C) 2024 The TWRP Open Source Project
#
# SPDX-License-Identifier: Apache-2.0
#

# Architecture
TARGET_ARCH := arm64
TARGET_ARCH_VARIANT := armv8-2a-dotprod
TARGET_CPU_ABI := arm64-v8a
TARGET_CPU_ABI2 :=
TARGET_CPU_VARIANT := generic
TARGET_CPU_VARIANT_RUNTIME := cortex-a76

# Bootloader
TARGET_BOOTLOADER_BOARD_NAME := $(PRODUCT_PLATFORM)
TARGET_NO_BOOTLOADER := true

# Platform
TARGET_BOARD_PLATFORM := $(PRODUCT_PLATFORM)

# Kernel
TARGET_KERNEL_ARCH := $(TARGET_ARCH)
BOARD_KERNEL_IMAGE_NAME := Image
TARGET_PREBUILT_KERNEL := $(DEVICE_PATH)/$(PRODUCT_DEVICE)/prebuilt/$(BOARD_KERNEL_IMAGE_NAME)
BOARD_INCLUDE_RECOVERY_DTBO := true
BOARD_PREBUILT_DTBOIMAGE := $(DEVICE_PATH)/$(PRODUCT_DEVICE)/prebuilt/dtbo.img

BOARD_KERNEL_CMDLINE := \
    androidboot.hardware=$(PRODUCT_PLATFORM) \
    loop.max_part=7

BOARD_KERNEL_PAGESIZE := 4096
BOARD_MKBOOTIMG_ARGS := \
    --dtb $(DEVICE_PATH)/$(PRODUCT_DEVICE)/prebuilt/dtb.img \
    --ramdisk_offset 0x01000000 \
    --dtb_offset 0 \
    --os_version 16.0.0 \
    --tags_offset 0x00000100 \
    --header_version 2

BOARD_ROOT_EXTRA_FOLDERS := \
    carrier \
    data_mirror \
    efs \
    keydata \
    keyrefuge \
    omr \
    optics \
    prism \
    spu

# Non-A/B device with a separate recovery partition. Declared explicitly (the
# TWRP-Test twrp-16.0 tree only adds update_engine_sideload when
# AB_OTA_UPDATER is true).
AB_OTA_UPDATER := false
BOARD_USES_RECOVERY_AS_BOOT := false

# Android 16: the recovery binary links against the boot control client and
# libandroidfw even on A-only devices. Ship the whole DT_NEEDED chain, not just
# the top library, or the linker kills recovery at every start (found the hard
# way on the F11 twrp-16.0 tree: init restarting 'recovery' every ~5 s).
TARGET_RECOVERY_DEVICE_MODULES += \
    libboot_control_client \
    android.hardware.boot-V1-ndk \
    libincfs \
    libsysutils

TW_RECOVERY_ADDITIONAL_RELINK_LIBRARY_FILES += \
    $(TARGET_OUT_SHARED_LIBRARIES)/libboot_control_client.so \
    $(TARGET_OUT_SHARED_LIBRARIES)/android.hardware.boot-V1-ndk.so \
    $(TARGET_OUT_SHARED_LIBRARIES)/libincfs.so \
    $(TARGET_OUT_SHARED_LIBRARIES)/libsysutils.so

# Android Verified Boot
BOARD_AVB_ENABLE := true
BOARD_AVB_ROLLBACK_INDEX := $(PLATFORM_SECURITY_PATCH_TIMESTAMP)
BOARD_AVB_RECOVERY_ALGORITHM := SHA256_RSA4096
BOARD_AVB_RECOVERY_KEY_PATH := external/avb/test/data/testkey_rsa4096.pem
BOARD_AVB_RECOVERY_ROLLBACK_INDEX := 1
BOARD_AVB_RECOVERY_ROLLBACK_INDEX_LOCATION := 1

# Partitions
BOARD_FLASH_BLOCK_SIZE := 4096

TARGET_USERIMAGES_USE_EXT4 := true
TARGET_USERIMAGES_USE_F2FS := true

# Encryption
PLATFORM_VERSION := 99.87.36
PLATFORM_VERSION_LAST_STABLE := $(PLATFORM_VERSION)
PLATFORM_SECURITY_PATCH := 2099-12-31
BOOT_SECURITY_PATCH := $(PLATFORM_SECURITY_PATCH)
VENDOR_SECURITY_PATCH := $(PLATFORM_SECURITY_PATCH)

# Recovery
TARGET_RECOVERY_PIXEL_FORMAT := ABGR_8888
TARGET_RECOVERY_FSTAB := $(DEVICE_PATH)/recovery.fstab
RECOVERY_SDCARD_ON_DATA := true

# Use mke2fs to create ext4 images
TARGET_USES_MKE2FS := true

# Device configuration (AERA_* names; raw TW_* only where AERA has no public name)
AERA_DEVICE_VERSION := ArtisanROM_v3.5.0
AERA_THEME := portrait_hdpi
AERA_BRIGHTNESS_PATH := "/sys/class/backlight/panel/brightness"
AERA_CUSTOM_CPU_TEMP_PATH := "/sys/class/thermal/thermal_zone0/temp"
TW_Y_OFFSET := 100
AERA_H_OFFSET := -100
AERA_NO_REBOOT_BOOTLOADER := true
AERA_HAS_DOWNLOAD_MODE := true
AERA_USE_SERIALNO_PROPERTY_FOR_DEVICE_ID := true
AERA_BACKUP_EXCLUSIONS := /data/fonts/files
AERA_EXTRA_LANGUAGES := true
AERA_EXCLUDE_APEX := true
AERA_EXCLUDE_DEFAULT_USB_INIT := true
AERA_ENABLE_FS_COMPRESSION := true
AERA_INCLUDE_NTFS_3G := true
AERA_INCLUDE_LIBRESETPROP := true
AERA_INCLUDE_RESETPROP := true
AERA_INCLUDE_REPACKTOOLS := true
AERA_INCLUDE_LPDUMP := true
AERA_INCLUDE_LPTOOLS := true
AERA_INCLUDE_LOGCAT := true
TARGET_USES_LOGD := true
