#!/usr/bin/env bash
H=/root/openwrt/staging_dir/target-mips_24kc_musl/usr/include/mac80211/net/cfg80211.h
n=$(grep -n "^struct cfg80211_ops {" "$H" | cut -d: -f1)
echo "struct at $n"
sed -n "${n},$((n+260))p" "$H" | grep -n -A3 "add_virtual_intf\|change_virtual_intf\|(\*add_key)\|(\*del_key)\|(\*get_key)\|set_default_key\|set_default_mgmt_key\|(\*add_station)\|(\*del_station)\|(\*change_station)\|(\*get_station)\|(\*dump_station)\|change_bss\|(\*scan)\|set_wiphy_params\|set_ap_chanwidth\|set_monitor_channel\|set_tx_power\|get_tx_power\|set_power_mgmt\|set_wds_peer\|rfkill_poll\|set_bitrate_mask\|(\*connect)\|(\*disconnect)\|remain_on_channel\|mgmt_tx\|update_mgmt_frame_registrations\|channel_switch\|dump_survey\|start_ap\|change_beacon\|stop_ap\|set_mac_acl\|start_radar_detection\|get_channel\|update_ft_ies\|external_auth\|set_pmksa\|del_pmksa\|flush_pmksa\|del_station\|set_qos_map" | head -120
