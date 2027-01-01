# Kernel modules for the recovery ramdisk (WLAN)

The prebuilt kernel is the **stock universal9830 4.19.87** (built from the
`stock` branch of ILYESwsa/exynos990-KernelSU-Next-SuSFS, run
"Build stock kernel (x1slte, AERA recovery)"), whose stock
`exynos9830-x1slte_defconfig` builds the **Broadcom BCM4375 driver
(`bcmdhd_101_16`, module name `dhd`) built in (=y)** together with
`CONFIG_CFG80211=y`. **No module staging is needed** — this directory is
kept only as a fallback slot.

`exynos_wifi_init` still looks here first for `dhd.ko`/`cfg80211.ko`
before falling back to the ROM's `/vendor_dlkm/lib/modules` and
`/vendor/lib/modules`, so a future `-m` kernel (or a KSU/BakaSU main
build where the module does match vermagic) can be dropped in without
touching any script.

Firmware/nvram (`bcmdhd_sta.bin`, `nvram_net.txt_m`, `bcmdhd_clm.blob`)
stays on the phone's `/vendor` (`/vendor/etc/wifi`), which recovery
mounts — nothing to ship here. Resolution is doubly covered:
`firmware_class.path=/vendor/etc/wifi` on the kernel cmdline (BoardConfig)
plus `/vendor/etc/wifi` in `ueventd.rc`'s `firmware_directories`.

Size note: the recovery image is at the 68.9 MB budget head
(`AERA_USE_EXTREME_COMPRESSION`); the stock 4.19.87 Image is 38,633,484
bytes (+2.5 MB vs the previous 4.19.325 ExtremeXT prebuilt) — watch the
recoveryimage size check after swapping kernels.
