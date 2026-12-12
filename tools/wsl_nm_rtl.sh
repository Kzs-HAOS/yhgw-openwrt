#!/usr/bin/env bash
K=/root/openwrt/build_dir/target-mips_24kc_musl/linux-realtek_rtl960x/rtl8192cd/rtl8192cd.ko
RE=$(ls /root/openwrt/staging_dir/toolchain-mips_24kc_gcc-*/bin/mips-openwrt-linux-*readelf 2>/dev/null | head -1)
echo "RE=$RE"
if [ -n "$RE" ]; then
  "$RE" -sW "$K" | awk '$7=="UND"{print $8}' | sort -u | grep -i 'wiphy\|cfg80211' | head -30
  echo ==== all-undef-count
  "$RE" -sW "$K" | awk '$7=="UND"{print $8}' | sort -u | wc -l
  echo ==== modinfo
  "$RE" -p .modinfo "$K" 2>/dev/null | head -5
fi
