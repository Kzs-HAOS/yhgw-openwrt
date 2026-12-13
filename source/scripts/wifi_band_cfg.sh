#!/bin/bash
S=/root/openwrt/package/kernel/rtl8192cd/src
echo '=== wiphy bands setup'
grep -rn 'wiphy->bands\|IEEE80211_BAND_5GHZ\|ieee80211_register_hw' "$S"/*.c | head -20
echo '=== interface/band selection'
grep -rnE 'wlan0|wlan%d|wlan_idx|iface_id|interface_id|band_type|priv->band' "$S"/8192cd_cfg80211.c "$S"/8192cd.c 2>/dev/null | head -30
echo '=== config.mk'
sed -n '1,80p' "$S/config.mk"
