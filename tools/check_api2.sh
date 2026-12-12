#!/bin/bash
H=/root/openwrt/build_dir/target-mips_24kc_musl/linux-realtek_rtl960x/mac80211-regular/backports-7.2/include/net/cfg80211.h
for s in cfg80211_new_sta cfg80211_del_sta cfg80211_del_sta_sinfo cfg80211_disconnected cfg80211_connect_result cfg80211_ibss_joined cfg80211_roamed; do
  echo "== $s"
  grep -n -B2 -A6 "[ (]$s(" "$H" | head -n 20
done
