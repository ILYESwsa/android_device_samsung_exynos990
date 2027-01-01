# Kernel modules for the recovery ramdisk (WLAN)

`exynos_wifi_init` looks for the Wi-Fi driver module here first, then in
the ROM's `/vendor_dlkm/lib/modules` and `/vendor/lib/modules` (those only
load when the ROM kernel is the same `yet_another_990_upstream` build as
the prebuilt recovery `Image`, i.e. matching vermagic).

Drop in, built against the exact tree/defconfig/toolchain that produced
`x1s/prebuilt/Image` (the build-x1slte.yml workflow artifacts):

- `cfg80211.ko` — only if `CONFIG_CFG80211=m` in that build
- `dhd.ko` — Samsung's Broadcom bcmdhd driver (`CONFIG_BCMDHD=m`)

The x1s DTS already carries the WLAN node
(`samsung,brcm-wlan`, `exynos990-x1s_common.dtsi`: WLAN_EN on gpb0-4,
host wake on gpa0-7), but the 5.15 tree currently ships **no bcmdhd
driver** — it has to be ported in (Samsung OSRC for SM-G980F 4.19 is the
original source; a 5.15-era Samsung bcmdhd such as the SM-S911B/S23
opensource kernel is an easier base) with `CONFIG_BCMDHD=m` and:

- `CONFIG_BCMDHD_FW_PATH="/vendor/etc/wifi/bcmdhd_sta.bin"`
- `CONFIG_BCMDHD_NVRAM_PATH="/vendor/etc/wifi/nvram_net.txt_m"`

The ROM gets Wi-Fi back the same way: add `dhd` to
`build/modules/x1slte.load` in the kernel repo so first-stage init loads
it on boot.

Firmware/nvram (`bcmdhd_sta.bin`, `bcmdhd_apsta.bin`, `bcmdhd_clm.blob`,
`nvram_net.txt_m`) stays on the phone's `/vendor` (`/vendor/etc/wifi`),
which recovery mounts — nothing to ship here. `ueventd.rc` in this tree
already lists `/vendor/etc/wifi` in `firmware_directories` so
`request_firmware()` from dhd resolves.

Size note: the recovery image is at the 68.9 MB budget head
(`AERA_USE_EXTREME_COMPRESSION`); dhd.ko xz-compresses well inside
`aera-runtime.tar.xz`, but watch the recoveryimage size after adding
modules.
