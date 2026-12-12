#!/usr/bin/env bash
f=/root/openwrt/package/kernel/rtl8192cd/src/8192cd_cfg80211.c
for name in realtek_change_beacon realtek_stop_ap realtek_cfg80211_add_key realtek_cfg80211_del_key realtek_cfg80211_get_key realtek_cfg80211_set_default_key realtek_cfg80211_set_default_mgmt_key realtek_cfg80211_add_station realtek_cfg80211_del_station realtek_cfg80211_change_station realtek_cfg80211_get_station realtek_cfg80211_dump_station realtek_cfg80211_set_wiphy_params realtek_cfg80211_set_ap_chanwidth realtek_cfg80211_set_tx_power realtek_cfg80211_get_tx_power realtek_cfg80211_set_bitrate_mask realtek_cfg80211_get_channel realtek_start_radar_detection realtek_cfg80211_change_bss realtek_cfg80211_set_monitor_channel; do
  echo "=== $name"
  grep -n -A5 "$name(" "$f" | grep -v '^--' | head -10
done
