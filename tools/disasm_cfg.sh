#!/bin/bash
OD=/root/openwrt/staging_dir/toolchain-mips_24kc_gcc-14.4.0_musl/bin/mips-openwrt-linux-musl-objdump
K=/root/openwrt/build_dir/target-mips_24kc_musl/linux-realtek_rtl960x/mac80211-regular/backports-7.2/net/wireless/cfg80211.ko
$OD -d --disassemble=nl80211_put_sta_rate "$K" | sed -n '395,475p'
