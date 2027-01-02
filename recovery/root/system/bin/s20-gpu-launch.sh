#!/system/bin/sh
# Stage the ROM's Mali/HWC2 stack for AERA (S20 x1s). Adapted from
# GlitchedBlue/android_device_xiaomi_selene-AERA (Apache-2.0).
# One-shot opt-in: touch /cache/recovery/aera-gpu, then reboot recovery.
# The flag is removed first, so a crash is followed by a software-rendered boot.
#
# Invoked from GpuRenderer::Initialize (patches/mali/0006), NOT from an init
# trigger: on this Samsung the recovery binary itself creates the
# /dev/block/by-name symlinks and mounts /cache only after init has finished,
# so a post-fs hook runs before the flag is even visible. At renderer time
# /cache is mounted and the by-name links exist.
export PATH=/system/bin:/sbin:/vendor/bin
LOG=/tmp/aera-gpu-boot.log
: > "$LOG"
log() {
    echo "$*" >> "$LOG"
    # Mirror to kmsg (ends up in the exported Diagnostics kernel.log) and to
    # the recovery log: /tmp is lost on reboot and the AERA log export does
    # not include files outside /tmp/recovery.
    echo "aera-gpu: $*" > /dev/kmsg 2>/dev/null
    echo "[gpu] $*" >> /tmp/recovery/log 2>/dev/null
    return 0
}

mkdir -p /cache
grep -q " /cache " /proc/mounts ||
    mount -t ext4 /dev/block/bootdevice/by-name/cache /cache 2>>"$LOG" ||
    mount -t ext4 /dev/block/by-name/cache /cache 2>>"$LOG"
[ -f /cache/recovery/aera-gpu ] || { log "GPU not requested"; exit 0; }
rm -f /cache/recovery/aera-gpu || exit 0
sync
log "opt-in flag found: staging the ROM graphics stack"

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

# A loop device is free when it exists but has an empty backing file. The
# sysfs attribute exists for every registered loop device, so testing for
# its existence alone would walk past all of them.
find_free_loop() {
    n=0
    while [ "$n" -lt 16 ]; do
        [ -e "/dev/block/loop$n" ] || { n=$((n + 1)); continue; }
        [ -z "$(cat /sys/block/loop$n/loop/backing_file 2>/dev/null)" ] &&
            { LOOP=/dev/block/loop$n; return 0; }
        n=$((n + 1))
    done
    return 1
}

run_losetup() {
    if command -v losetup >/dev/null 2>&1; then
        losetup "$@"
    else
        /sbin/busybox losetup "$@"
    fi
}

mount_part() {
    find_partition "$1" || { log "no partition $1 in super metadata"; return 1; }
    find_free_loop || { log "no free loop device for $1"; return 1; }
    run_losetup -o "$P_OFF" -S "$P_SIZE" -r "$LOOP" "$SUPER" >>"$LOG" 2>&1 || return 1
    mkdir -p "$2"
    mount -t ext4 -o ro "$LOOP" "$2" >>"$LOG" 2>&1 ||
        mount -t erofs -o ro "$LOOP" "$2" >>"$LOG" 2>&1
}

old_enforce=$(getenforce 2>/dev/null)
setenforce 0 2>>"$LOG"
log "SELinux: $old_enforce -> $(getenforce 2>/dev/null) (loop mounts need Permissive)"

dd if="$SUPER" of=/tmp/lp_meta.bin bs=4096 skip=3 count=17 2>>"$LOG"
[ "$(read_u32 /tmp/lp_meta.bin 0)" = 1095520304 ] || { log "no LP metadata at 12288"; exit 0; }

V=/gpu/stock-vendor
mount_part vendor $V || { log "vendor staging failed"; exit 0; }
mount_part system /gpu/stock-system || { log "system staging failed"; exit 0; }
SYS=/gpu/stock-system/system
log "stock vendor mounted at $V, stock system at /gpu/stock-system"

# What the ROM actually ships - a name mismatch is visible in the log.
log "vendor egl: $(ls $V/lib64/egl 2>/dev/null | tr '\n' ' ')"
log "vendor graphics hw: $(ls $V/lib64/hw 2>/dev/null | grep -iE 'gralloc|composer|allocator|mapper|egl' | tr '\n' ' ')"

# Resolve the graphics HALs by Samsung's names, with globs as fallback so a
# different ROM version still stages instead of failing on a literal.
EGL_LIB=$V/lib64/egl/libGLES_mali.so
[ -f "$EGL_LIB" ] || EGL_LIB=$V/lib64/egl/libEGL_mali.so
[ -f "$EGL_LIB" ] || EGL_LIB=$V/lib64/egl/libEGL_samsung.so
GLES_LIB=$V/lib64/egl/libGLES_mali.so
[ -f "$GLES_LIB" ] || GLES_LIB=$V/lib64/egl/libGLESv2_mali.so
GRALLOC=$V/lib64/hw/gralloc.exynos990.so
[ -f "$GRALLOC" ] || GRALLOC=$(ls $V/lib64/hw/gralloc.exynos*.so 2>/dev/null | head -n 1)
[ -f "$GRALLOC" ] || GRALLOC=$(ls $V/lib64/hw/gralloc.*.so 2>/dev/null | head -n 1)
HWC=$V/lib64/hw/hwcomposer.exynos990.so
[ -f "$HWC" ] || HWC=$(ls $V/lib64/hw/hwcomposer.exynos*.so 2>/dev/null | head -n 1)
[ -f "$HWC" ] || HWC=$(ls $V/lib64/hw/hwcomposer.*.so 2>/dev/null | head -n 1)
if [ ! -f "$GLES_LIB" ] && [ ! -f "$EGL_LIB" ]; then
    log "missing Mali EGL/GLES driver in $V/lib64/egl"
    exit 0
fi
if [ -z "$GRALLOC" ] || [ -z "$HWC" ]; then
    log "missing gralloc('$GRALLOC') or hwcomposer('$HWC') in $V/lib64/hw"
    exit 0
fi
log "mali driver: $GLES_LIB (EGL: $EGL_LIB)"
log "gralloc:     $GRALLOC"
log "hwcomposer:  $HWC"

mkdir -p /gpu/lib64/hw
for lib in $SYS/lib64/*.so $V/lib64/*.so $V/lib64/hw/*.so; do
    [ -e "$lib" ] || continue
    name=${lib##*/}
    case "$name" in libc.so|libm.so|libdl.so) continue ;; esac
    ln -sf "$lib" "/gpu/lib64/$name"
done
ln -sf "$GLES_LIB" /gpu/lib64/libEGL.so
ln -sf "$GLES_LIB" /gpu/lib64/libGLESv1_CM.so
ln -sf "$GLES_LIB" /gpu/lib64/libGLESv2.so
# The running recovery's linker pieces and libc++ must win over the ROM's.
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
setprop ro.aera.gpu.gralloc "$GRALLOC"
setprop ro.aera.gpu.hwcomposer "$HWC"
setprop ro.aera.gpu.mali_permitted_paths /gpu:/gpu/stock-vendor:/gpu/stock-system:/vendor
setprop ro.aera.gpu.mali_driver "$GLES_LIB"
log "GPU stack staged"
