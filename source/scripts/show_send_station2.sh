#!/bin/bash
F=/root/openwrt/build_dir/target-mips_24kc_musl/linux-realtek_rtl960x/mac80211-regular/backports-7.2/net/wireless/nl80211.c
sed -n '8040,8135p' "$F"
echo =====
sed -n '8540,8580p' "$F"
