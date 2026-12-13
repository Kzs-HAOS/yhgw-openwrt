#!/bin/bash
D=/root/openwrt/build_dir/target-mips_24kc_musl/linux-realtek_rtl960x/mac80211-regular/backports-7.2/net/wireless
grep -n "void cfg80211_new_sta" "$D"/util.c "$D"/*.c
sed -n "/void cfg80211_new_sta/,/^}/p" "$D"/util.c
