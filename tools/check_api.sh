#!/bin/bash
H=/root/openwrt/build_dir/target-mips_24kc_musl/linux-realtek_rtl960x/mac80211-regular/backports-7.2/include/net/cfg80211.h
grep -n "cfg80211_new_sta\|cfg80211_del_sta\|cfg80211_connect_result\|cfg80211_disconnected\|cfg80211_ibss_joined" "$H" | head -n 20
echo ====
sed -n '21625,21660p' /root/openwrt/build_dir/target-mips_24kc_musl/linux-realtek_rtl960x/mac80211-regular/backports-7.2/net/wireless/nl80211.c
