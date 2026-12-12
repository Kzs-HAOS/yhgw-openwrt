#!/usr/bin/env bash
f=/root/openwrt/package/kernel/rtl8192cd/src/8192cd_cfg80211.c
for name in realtek_cfg80211_add_iface realtek_cfg80211_del_iface realtek_cfg80211_change_iface realtek_start_radar_detection realtek_cfg80211_external_auth realtek_update_ft_ies realtek_set_mac_acl realtek_dump_survey realtek_cfg80211_scan realtek_cfg80211_set_power_mgmt realtek_update_mgmt_frame_registrations realtek_cfg80211_channel_switch realtek_mgmt_tx realtek_remain_on_channel realtek_cancel_remain_on_channel realtek_start_ap realtek_cfg80211_suspend realtek_cfg80211_resume; do
  echo "=== $name"
  grep -n -A6 "^[a-z].*$name(" "$f" | head -12
done
echo "=== cfg80211_ap_update"
grep -n -A12 'struct cfg80211_ap_update {' /root/openwrt/staging_dir/target-mips_24kc_musl/usr/include/mac80211/net/cfg80211.h
echo "=== realtek_get_priv"
grep -n -A12 'static.*realtek_get_priv' "$f" | head -20
