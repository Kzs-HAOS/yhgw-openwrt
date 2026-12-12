#!/bin/bash
S=/root/openwrt/package/kernel/rtl8192cd/src
grep -rn "pre_init_system_cfg_8822b\|download_firmware_88xx" "$S"/8192cd_hw.c "$S"/8192cd_osdep.c "$S"/platform/*.c 2>/dev/null | head -n 20
echo ==== start_ap
sed -n '/static int realtek_start_ap/,/^}/p' "$S"/8192cd_cfg80211.c | head -n 120
