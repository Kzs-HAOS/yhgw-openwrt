#!/bin/bash
S=/root/openwrt/package/kernel/rtl8192cd/src
echo '=== ops start_ap / bss_info'
grep -rn 'start_ap\|cfg80211_ap_settings\|hidden_ssid\|ignore_broadcast\|ssid_len' "$S"/8192cd_cfg80211.c | head -30
echo '=== beacon build'
grep -rn 'beacon' "$S"/8192cd_cfg80211.c | head -20
echo '=== mib ssid set'
grep -rn 'set_mib\|MIB_SSID\|ssid' "$S"/8192cd_cfg80211.c | head -30
