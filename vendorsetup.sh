#!/bin/bash
#
# Copyright (C) 2024 The TWRP Open Source Project
# SPDX-License-Identifier: Apache-2.0
#
# AERA Recovery environment for the Samsung Galaxy S20 (x1s, Exynos 990).
# Usage: export AERA_BUILD_DEVICE=x1s BEFORE sourcing build/envsetup.sh
# (AERA wiki). Same layout as the F11 (CPH1911) and selene AERA trees.

FDEVICE="x1s"

aera_get_target_device() {
    local chkdev
    chkdev=$(echo "$BASH_SOURCE" | grep -w "$FDEVICE")
    if [ -n "$chkdev" ]; then
        AERA_BUILD_DEVICE="$FDEVICE"
    else
        chkdev=$(set | grep BASH_ARGV | grep -w "$FDEVICE")
        [ -n "$chkdev" ] && AERA_BUILD_DEVICE="$FDEVICE"
    fi
}

if [ -z "$1" ] && [ -z "$AERA_BUILD_DEVICE" ]; then
    aera_get_target_device
fi

if [ "$1" = "$FDEVICE" ] || [ "$AERA_BUILD_DEVICE" = "$FDEVICE" ]; then
    export LC_ALL="C"
    export AERA_PRODUCT_PREFIX=AERA
    export AERA_BUILD_STATUS=Unofficial
    export AERA_BUILD_TYPE=Alpha
    export AERA_MAINTAINER="ILYESwsa"
    # Stock Android 10-13 vendor under an Android 16 recovery: the treble
    # check would always fail.
    export AERA_NO_TREBLE_COMPATIBILITY_CHECK=1
    export AERA_VANILLA_BUILD=1
    export AERA_ENABLE_ROOT_MANAGER=0
    export AERA_ALLOW_EARLY_SETTINGS_LOAD=1
    export AERA_USE_UPDATED_MAGISKBOOT=1
    # Read by the vendor packaging script (AERA_A16.sh) from the ENVIRONMENT
    # with a strict `= 1` check; a BoardConfig make variable never reaches it.
    export AERA_EXCLUDE_NANO_EDITOR=1
    # Samsung Exynos dynamic-partition workaround of the AERA packaging
    # script (drops bash/aapt from the ramdisk; needs a clean build).
    export AERA_DYNAMIC_SAMSUNG_FIX=1
    # Settings on the (unencrypted) cache partition so they survive reboots
    # but stay reachable before /data is decrypted.
    export AERA_SETTINGS_ROOT_DIRECTORY=/cache/recovery
    export AERA_MISCELLANEOUS_ROOT_DIRECTORY=/sdcard
    # Samsung Galaxy S20 4G/5G (SM-G980F / SM-G981B)
    export TARGET_DEVICE_ALT="x1s"
    export AERA_TARGET_DEVICES="$TARGET_DEVICE_ALT"
    unset AERA_MAINTAINER_PATCH_VERSION
fi
