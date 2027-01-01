#!/system/bin/sh
# Stage the ROM's Mali/HWC2 stack for AERA (S20 x1s). Adapted from
# GlitchedBlue/android_device_xiaomi_selene-AERA (Apache-2.0).
# One-shot opt-in: touch /cache/recovery/aera-gpu, then reboot recovery.
# The flag is removed first, so a crash is followed by a software-rendered boot.
export PATH=/system/bin:/sbin:/vendor/bin
LOG=/tmp/aera-gpu-boot.log
: > "$LOG"
log() { echo "$*" >> "$LOG"; }

mkdir -p /cache
grep -q " /cache " /proc/mounts ||
    mount -t ext4 /dev/block/bootdevice/by-name/cache /cache 2>>"$LOG" ||
    mount -t ext4 /dev/block/by-name/cache /cache 2>>"$LOG"
[ -f /cache/recovery/aera-gpu ] || { log "GPU not requested"; exit 0; }
rm -f /cache/recovery/aera-gpu || exit 0
sync

SUPER=/dev/block/bootdevice/by-name/super
[ -e "$SUPER" ] || SUPER=/dev/block/by-name/super

read_u32() { od -An -tu4 -j "$2" -N 4 "$1" 2>/dev/null | tr -d ' \r\n'; }

# Sets P_OFF/P_SIZE (bytes) for a single-extent logical partition.
find_partition() {
    mf=/tmp/lp_meta.bin
    hsz=$(read_u32 $mf 8); p_off=$(read_u32 $mf 80); p_num=$(read_u32 $mf 84)
    p_esz=$(read_u32 $mf 88); e_off=$(read_u32 $mf 92); e_esz=$(read_u32 $mf 100)
    i=0
    while [ "$i" -lt "${p_num:-0}" ]; do
        pos=$((hsz + p_off + i * p_esz))
        nm=$(dd if=$mf bs=1 skip=$pos count=36 2>/dev/null | tr -d '\000')
        if [ "$nm" = "$1" ]; then
            first=$(read_u32 $mf $((pos + 40)))
            [ "$(read_u32 $mf $((pos + 44)))" = 1 ] || return 1
            ex=$((hsz + e_off + first * e_esz))
            P_OFF=$(awk "BEGIN { printf \"%.0f\", $(read_u32 $mf $((ex + 12))) * 512 }")
            P_SIZE=$(awk "BEGIN { printf \"%.0f\", $(read_u32 $mf $ex) * 512 }")
            return 0
        fi
        i=$((i + 1))
    done
    return 1
}

mount_part() {
    find_partition "$1" || { log "no partition $1"; return 1; }
    n=0
    while [ -e "/sys/block/loop$n/loop/backing_file" ]; do n=$((n + 1)); done
    losetup -o "$P_OFF" -S "$P_SIZE" -r /dev/block/loop$n "$SUPER" >>"$LOG" 2>&1 || return 1
    mkdir -p "$2"
    mount -t ext4 -o ro /dev/block/loop$n "$2" >>"$LOG" 2>&1 ||
        mount -t erofs -o ro /dev/block/loop$n "$2" >>"$LOG" 2>&1
}

setenforce 0 2>>"$LOG"
dd if="$SUPER" of=/tmp/lp_meta.bin bs=4096 skip=3 count=17 2>>"$LOG"
[ "$(read_u32 /tmp/lp_meta.bin 0)" = 1095520304 ] || { log "no LP metadata"; exit 0; }

V=/gpu/stock-vendor
mount_part vendor $V || exit 0
mount_part system /gpu/stock-system || exit 0
SYS=/gpu/stock-system/system
for f in $V/lib64/egl/libGLES_mali.so $V/lib64/hw/gralloc.exynos990.so \
         $V/lib64/hw/hwcomposer.exynos990.so; do
    [ -f "$f" ] || { log "missing $f"; exit 0; }
done

mkdir -p /gpu/lib64/hw
for lib in $SYS/lib64/*.so $V/lib64/*.so $V/lib64/hw/*.so; do
    [ -e "$lib" ] || continue
    name=${lib##*/}
    case "$name" in libc.so|libm.so|libdl.so) continue ;; esac
    ln -sf "$lib" "/gpu/lib64/$name"
done
for name in libEGL.so libGLESv1_CM.so libGLESv2.so; do
    ln -sf $V/lib64/egl/libGLES_mali.so /gpu/lib64/$name
done
# The running recovery's linker pieces and libc++ must win over Android 11's.
for name in ld-android.so libdl_android.so libc++.so libandroidicu.so libicuuc.so libicui18n.so; do
    [ -f /system/lib64/$name ] || continue
    rm -f /gpu/lib64/$name
    cp /system/lib64/$name /gpu/lib64/$name
done

# Vendor code also loads some libraries by absolute /vendor path.
mkdir -p /vendor/lib64/hw
for lib in $V/lib64/*.so $V/lib64/hw/*.so; do
    [ -e "$lib" ] || continue
    dst=/vendor/lib64/${lib#$V/lib64/}
    [ -e "$dst" ] || ln -s "$lib" "$dst"
done

setprop ro.aera.gpu.mali_libraries /gpu/lib64
setprop ro.aera.gpu.gralloc $V/lib64/hw/gralloc.exynos990.so
setprop ro.aera.gpu.hwcomposer $V/lib64/hw/hwcomposer.exynos990.so
setprop ro.aera.gpu.mali_permitted_paths /gpu:/gpu/stock-vendor:/gpu/stock-system:/vendor
setprop ro.aera.gpu.mali_driver $V/lib64/egl/libGLES_mali.so
log "GPU stack staged"
