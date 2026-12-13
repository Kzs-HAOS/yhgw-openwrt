#!/usr/bin/env bash
H=/root/openwrt/build_dir/target-mips_24kc_musl/linux-realtek_rtl960x/linux-6.18.55/include/net/cfg80211.h
grep -n "add_virtual_intf\|change_virtual_intf\|(\*add_key)\|(\*del_key)\|(\*get_key)\|change_beacon\|remain_on_channel\|(\*scan)\|start_ap\|stop_ap\|(\*del_station)\|(\*change_station)\|set_wiphy_params\|(\*mgmt_tx)\|(\*channel_switch)\|external_auth\|update_ft_ies\|set_mac_acl\|(\*suspend)\|(\*resume)\|set_ap_chanwidth\|(\*connect)\|(\*disconnect)\|set_power_mgmt\|(\*dump_survey)\|(\*get_channel)" "$H" | head -60
echo "=== struct cfg80211_ops line ==="
grep -n "struct cfg80211_ops {" "$H"
echo "=== kernel version ==="
grep -n "LINUX_VERSION_CODE\|SUBLEVEL" /root/openwrt/build_dir/target-mips_24kc_musl/linux-realtek_rtl960x/linux-6.18.55/Makefile | head -3
