#!/usr/bin/env bash
H=/root/openwrt/staging_dir/target-mips_24kc_musl/usr/include/mac80211/net/cfg80211.h
grep -n "(\*add_key)\|(\*change_beacon)\|(\*add_virtual_intf)\|(\*stop_ap)\|(\*set_wiphy_params)\|(\*get_key)\|(\*change_virtual_intf)\|(\*del_station)" "$H"
echo "=== lines ==="
sed -n '/^struct cfg80211_ops {/,/^};/p' "$H" | head -80
