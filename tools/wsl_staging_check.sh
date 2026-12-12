#!/usr/bin/env bash
S=/root/openwrt/staging_dir/target-mips_24kc_musl/usr/include
H="$S/mac80211-backport/net/cfg80211.h"
ls -l "$H" 2>&1
grep -n "(\*add_key)\|(\*change_beacon)\|(\*add_virtual_intf)\|(\*stop_ap)\|(\*set_wiphy_params)" "$H" 2>/dev/null | head
echo "=== backport version ==="
grep -rn "BACKPORT_VERSION\|CPTCFG_VERSION" "$S/mac80211-backport/backport/autoconf.h" 2>/dev/null | head -5
ls "$S/mac80211-backport/" 
