#!/bin/bash
F=/root/openwrt/build_dir/target-mips_24kc_musl/linux-realtek_rtl960x/mac80211-regular/backports-7.2/net/wireless/nl80211.c
grep -n "nl80211_send_station" "$F" | head
sed -n '7300,7400p' "$F"
