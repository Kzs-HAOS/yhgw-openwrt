#!/usr/bin/env bash
SRC=/root/gpl_src/rtl8192cd/linux-5.10.x/drivers/net/wireless/realtek/rtl8192cd
DST=/mnt/c/Users/Km070/Documents/Trae-CN/temp_20261204_01/vendor/src
mkdir -p "$DST"
for f in 8192cd_cfg80211.c 8192cd_cfg80211.h 8192cd_osdep.c 8192cd.h 8192cd_headers.h osdep_service.h osdep_service_linux.h platform.mk 8192cd_net80211.c 8192cd_psk_hapd.c; do
  [ -f "$SRC/$f" ] && cp "$SRC/$f" "$DST/" && echo "copied $f"
done
wc -l "$DST"/* 2>/dev/null | tail -12
