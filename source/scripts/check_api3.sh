#!/bin/bash
H=/root/openwrt/build_dir/target-mips_24kc_musl/linux-realtek_rtl960x/mac80211-regular/backports-7.2/include/net/cfg80211.h
for s in cfg80211_cac_event cfg80211_radar_event cfg80211_ready_on_channel cfg80211_remain_on_channel_expired cfg80211_mgmt_tx_status cfg80211_rx_mgmt cfg80211_michael_mic_failure cfg80211_scan_done cfg80211_inform_bss cfg80211_notify_new_peer_candidate cfg80211_port_authorized; do
  echo "== $s"
  grep -nE "^(void|int|bool|struct) .*${s}\(" "$H" | head -n 3
done
echo "==== driver calls ===="
grep -rn "cfg80211_" /root/openwrt/package/kernel/rtl8192cd/src/8192cd_cfg80211.c | grep -v "^\s*\*" | grep -E "\(" | grep -oE "cfg80211_[a-z_0-9]+\(" | sort | uniq -c | sort -rn | head -n 40
