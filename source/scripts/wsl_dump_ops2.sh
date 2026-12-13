#!/usr/bin/env bash
H=/root/openwrt/staging_dir/target-mips_24kc_musl/usr/include/mac80211/net/cfg80211.h
n=$(grep -n "^struct cfg80211_ops {" "$H" | cut -d: -f1)
sed -n "$((n+190)),$((n+290))p" "$H"
