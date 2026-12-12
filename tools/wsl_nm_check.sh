#!/usr/bin/env bash
TC=/root/openwrt/staging_dir/toolchain-mips_24kc_gcc-14.4.0_musl/bin
KO=/root/openwrt/build_dir/target-mips_24kc_musl/linux-realtek_rtl960x/rtl8192cd/rtl8192cd.ko
"$TC/mips-openwrt-linux-musl-nm" -u "$KO" | grep -ci wiphy
"$TC/mips-openwrt-linux-musl-nm" -u "$KO" | grep -i "wiphy_register\|cfg80211_" | head -8
echo "total undefined: $("$TC/mips-openwrt-linux-musl-nm" -u "$KO" | wc -l)"
