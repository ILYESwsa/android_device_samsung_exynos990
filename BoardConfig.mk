#
# Copyright (C) 2024 The Android Open Source Project
# Copyright (C) 2024 The TWRP Open Source Project
#
# SPDX-License-Identifier: Apache-2.0
#
# AERA Recovery (aera-16.0) board configuration for the Samsung Galaxy S20
# (x1s, Exynos 990). Restructured to the AERA layout (marie/selene style):
# all AERA_* device configuration lives in this file, the fstab lives at
# recovery/root/system/etc/recovery.fstab and everything under recovery/root/
# is staged into the ramdisk by AERA's build/make (no manual
# PRODUCT_COPY_FILES rules needed).
#

DEVICE_PATH := device/samsung/exynos990

# Build compatibility (the AERA manifest strips many projects; see selene)
ALLOW_MISSING_DEPENDENCIES := true
BUILD_BROKEN_MISSING_REQUIRED_MODULES := true
BUILD_BROKEN_DUP_RULES := true
BUILD_BROKEN_ELF_PREBUILT_PRODUCT_COPY_FILES := true
BUILD_BROKEN_PLUGIN_VALIDATION := soong-libaosprecovery_defaults soong-libguitwrp_defaults soong-libminuitwrp_defaults soong-vold_defaults

# Architecture (64-bit only, like the android-12.1 tree)
TARGET_ARCH := arm64
TARGET_ARCH_VARIANT := armv8-2a-dotprod
TARGET_CPU_ABI := arm64-v8a
TARGET_CPU_ABI2 :=
TARGET_CPU_VARIANT := generic
TARGET_CPU_VARIANT_RUNTIME := cortex-a76

# Bootloader / platform
TARGET_BOOTLOADER_BOARD_NAME := exynos990
TARGET_NO_BOOTLOADER := true
TARGET_BOARD_PLATFORM := exynos990
TARGET_OTA_ASSERT_DEVICE := x1s

# Kernel: prebuilt Image + separate dtb/dtbo (boot header v2, 4096 pagesize)
TARGET_KERNEL_ARCH := arm64
BOARD_KERNEL_IMAGE_NAME := Image
TARGET_PREBUILT_KERNEL := $(DEVICE_PATH)/x1s/prebuilt/$(BOARD_KERNEL_IMAGE_NAME)
BOARD_INCLUDE_RECOVERY_DTBO := true
BOARD_PREBUILT_DTBOIMAGE := $(DEVICE_PATH)/x1s/prebuilt/dtbo.img

BOARD_KERNEL_CMDLINE := \
    androidboot.hardware=exynos990 \
    loop.max_part=7 \
    firmware_class.path=/vendor/etc/wifi

BOARD_KERNEL_PAGESIZE := 4096
BOARD_MKBOOTIMG_ARGS := \
    --dtb $(DEVICE_PATH)/x1s/prebuilt/dtb.img \
    --ramdisk_offset 0x01000000 \
    --dtb_offset 0 \
    --os_version 16.0.0 \
    --tags_offset 0x00000100 \
    --header_version 2

# Legacy NON-A/B device with a dedicated recovery partition. Declared
# explicitly: AERA only adds update_engine_sideload to the ramdisk when
# AB_OTA_UPDATER is true, and this device must not get it.
AB_OTA_UPDATER := false
BOARD_USES_RECOVERY_AS_BOOT := false

# Android 16: the recovery binary links against the boot control client and
# libandroidfw even on A-only devices. Ship the whole DT_NEEDED chain, not
# just the top library, or the linker kills recovery at every start (found
# the hard way on the F11 twrp-16.0 tree: init restarting 'recovery' every
# ~5 s).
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
BOARD_BOOTIMAGE_PARTITION_SIZE := 61865984
BOARD_DTBOIMG_PARTITION_SIZE := 8388608
BOARD_RECOVERYIMAGE_PARTITION_SIZE := 69009408

# Dynamic partitions (super: system odm product vendor)
BOARD_SUPER_PARTITION_SIZE := 9437184000
BOARD_SUPER_PARTITION_GROUPS := group_basic
BOARD_GROUP_BASIC_SIZE := 9432989696
BOARD_GROUP_BASIC_PARTITION_LIST := system odm product vendor

BOARD_PARTITION_LIST := $(call to-upper, $(BOARD_GROUP_BASIC_PARTITION_LIST))
$(foreach p, $(BOARD_PARTITION_LIST), $(eval BOARD_$(p)IMAGE_FILE_SYSTEM_TYPE := ext4))
$(foreach p, $(BOARD_PARTITION_LIST), $(eval TARGET_COPY_OUT_$(p) := $(call to-lower, $(p))))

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

# Filesystems
TARGET_USERIMAGES_USE_EXT4 := true
TARGET_USERIMAGES_USE_F2FS := true
TARGET_USES_MKE2FS := true

# OS version / patch level (AERA convention: 99.87.36 mirrors the platform
# the recovery is built against; the boot header advertises 16.0.0 above)
PLATFORM_VERSION := 99.87.36
PLATFORM_VERSION_LAST_STABLE := $(PLATFORM_VERSION)
PLATFORM_SECURITY_PATCH := 2099-12-31
BOOT_SECURITY_PATCH := $(PLATFORM_SECURITY_PATCH)
VENDOR_SECURITY_PATCH := $(PLATFORM_SECURITY_PATCH)

# ---------------------------------------------------------------------------
# FBE decryption (Teegris TEE + keymaster 4.0), ported from the ExtremeXT
# x1s "decryption" branch - the recipe that decrypts AOSP-lineage data on
# this device. The stock OneUI /data keys are Knox-wrapped and will NOT
# decrypt in any third-party recovery (the trustlets reject the wrapped
# key blobs); custom-ROM data with standard fscrypt v2 policies will.
# Blobs live in recovery/root/vendor/{bin,lib64,tee}, services are wired in
# recovery/root/init.recovery.teegris.rc.
# ---------------------------------------------------------------------------
# /metadata is a real, separately encrypted partition (fstab keydirectory=)
BOARD_USES_METADATA_PARTITION := true

# DECRYPTION IS OFF. Nothing below was deleted: the blobs, the Teegris rc and the
# keymaster settings are all still in the tree. To turn it back on, set these three
# to true and re-enable the "import /init.recovery.teegris.rc" line in
# recovery/root/init.recovery.exynos990.rc.
# (true pulls keystore2/vold crypto modules into the ramdisk and relinks recovery)
AERA_INCLUDE_CRYPTO := false
AERA_INCLUDE_CRYPTO_FBE := false
AERA_INCLUDE_FBE_METADATA_DECRYPT := false

# The Teegris stack provides keymaster 4.0 (HIDL); keystore2's km_compat
# layer wraps it as AIDL KeyMint for vold. FORCE requires a DEFAULT version
# or aera_build.mk errors out ("...also requires OF_DEFAULT_KEYMASTER_VERSION").
AERA_DEFAULT_KEYMASTER_VERSION := 4.0
AERA_FORCE_KEYMASTER_VER := true

# Recovery
# Common-tree staging: the board-config search resolves TARGET_DEVICE_DIR to
# device/samsung/exynos990/x1s (the per-device BoardConfig), but recovery/root
# lives at the tree root shared by all exynos990 devices. AERA's build/make
# only auto-copies $(TARGET_DEVICE_DIR)/recovery/root, so point it at the
# common tree directory explicitly (the android-12.1 tree instead used a
# manual find-copy-subdir-files rule in device.mk, which is gone here).
TARGET_RECOVERY_DEVICE_DIRS := device/samsung/exynos990
TARGET_RECOVERY_FSTAB := $(DEVICE_PATH)/recovery/root/system/etc/recovery.fstab
TARGET_RECOVERY_PIXEL_FORMAT := BGRA_8888
RECOVERY_SDCARD_ON_DATA := true
AERA_SKIP_ADDITIONAL_FSTAB := true

# fastbootd is compiled into the recovery binary (librecovery_fastboot);
# there is no separate fastbootd module in AERA 16.
AERA_INCLUDE_FASTBOOTD := true

# Ramdisk budget. The recovery partition holds 69,009,408 bytes and AVB plus
# the image header shrink the usable budget to 68,939,776. With the plain
# gzipped ramdisk the image came out at 70,201,344 bytes (first aera-16.0
# build, ci-logs run 51415274079) - about 1.06 MB over. The 36 MB prebuilt
# kernel cannot shrink, so the runtime is packed into aera-runtime.tar.xz
# inside the ramdisk instead (AERA_USE_EXTREME_COMPRESSION; early init
# unpacks it in RAM, the outer gzip compression the bootloader sees is
# unchanged). This is the same mechanism that fitted the CPH1989 image.
AERA_USE_EXTREME_COMPRESSION := 1

# ---------------------------------------------------------------------------
# Device configuration (AERA_* public names; every name below is verified
# against bootable/recovery/aera_config.mk's translation map)
# ---------------------------------------------------------------------------
AERA_MAINTAINER := ILYESwsa
AERA_DEVICE_VERSION := ArtisanROM_v3.5.0

# UI: 1440x3200 AMOLED with a centered punch-hole camera (design metrics
# follow the official infiniti/lighthouse trees: 1440-wide design space,
# 141 px status bar, centered icons with side indents)
AERA_THEME := portrait_hdpi
AERA_UI_ADAPTIVE_RESOLUTION := true
AERA_SCREEN_H := 3200
AERA_STATUS_H := 141
AERA_STATUS_ICONS_ALIGN := center
AERA_STATUS_INDENT_LEFT := 90
AERA_STATUS_INDENT_RIGHT := 90
AERA_HIDE_NOTCH := 1
AERA_OPTIONS_LIST_NUM := 6
AERA_FRAMERATE := 60

# Display offsets kept from the android-12.1 tree (Exynos panel)
AERA_Y_OFFSET := 100
AERA_H_OFFSET := -100

# Backlight (Samsung panel node, range kept from android-12.1)
AERA_BRIGHTNESS_PATH := "/sys/class/backlight/panel/brightness"
AERA_MAX_BRIGHTNESS := 25500
AERA_DEFAULT_BRIGHTNESS := 12800

# Thermal
AERA_CUSTOM_CPU_TEMP_PATH := "/sys/class/thermal/thermal_zone0/temp"

# Samsung device behaviour (from the android-12.1 tree)
AERA_NO_REBOOT_BOOTLOADER := true
AERA_HAS_DOWNLOAD_MODE := true
AERA_USE_SERIALNO_PROPERTY_FOR_DEVICE_ID := true
AERA_BACKUP_EXCLUSIONS := /data/fonts/files

# Tools
AERA_USE_TOOLBOX := true
AERA_ENABLE_FS_COMPRESSION := true
AERA_INCLUDE_NTFS_3G := true
AERA_INCLUDE_LIBRESETPROP := true
AERA_INCLUDE_RESETPROP := true
AERA_INCLUDE_REPACKTOOLS := true
AERA_INCLUDE_LPDUMP := true
AERA_INCLUDE_LPTOOLS := true

# WLAN: enables the AERA Wi-Fi UI (OF_ENABLE_WLAN) and builds/relinks
# wpa_supplicant, wpa_cli, dhcptool, aera-netfs and the supplicant NDK
# libraries into the recovery ramdisk. Requires external/wpa_supplicant_8
# cloned at -b android16-s2-release in the AERA environment (aera_build.mk
# errors out otherwise; CI clones it after the repo sync). Device bring-up
# lives in recovery/root/init.recovery.wifi.rc: the prebuilt kernel is the
# stock universal9830 4.19.87 (exynos990-KernelSU-Next-SuSFS "stock" branch)
# with the Broadcom BCM4375 bcmdhd driver built in (=y), so no modules are
# staged - firmware_class.path above + ueventd's firmware_directories make
# request_firmware() resolve bcmdhd_sta.bin / nvram_net.txt_m from the
# mounted /vendor.
AERA_ENABLE_WLAN := 1

# Content
AERA_EXTRA_LANGUAGES := true
AERA_EXCLUDE_APEX := true
# The tree ships its own recovery/root/init.recovery.usb.rc
AERA_EXCLUDE_DEFAULT_USB_INIT := true
AERA_FORCE_PREBUILT_KERNEL := 1

# Logging for bring-up
TARGET_USES_LOGD := true
AERA_INCLUDE_LOGCAT := true

# NOTE: all AERA_* device configuration must live in this file (BoardConfig.mk).
# bootable/recovery/aera_config.mk runs from build/make/core/config.mk right
# after the device BoardConfig, so values set only in product .mk files are
# read too late and silently never apply. Same placement as marie/selene.
