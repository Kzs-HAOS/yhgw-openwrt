#!/usr/bin/env bash
SRC=/root/openwrt/package/kernel/rtl8192cd/src
DST=/mnt/c/Users/Km070/Documents/Trae-CN/temp_20261204_01/vendor/src
cp -f "$SRC/8192cd_cfg80211.c" "$SRC/8192cd_hw.c" "$SRC/8192cd_psk_hapd.c" "$SRC/compat_618.h" "$DST/"
cp -f /root/openwrt/target/linux/realtek/patches-6.18/823-export-dev-change-name.patch /mnt/c/Users/Km070/Documents/Trae-CN/temp_20261204_01/tools/
ls -l "$DST/8192cd_cfg80211.c" "$DST/compat_618.h" "$DST/8192cd_hw.c" "$DST/8192cd_psk_hapd.c"
