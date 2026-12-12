#!/usr/bin/env bash
set -e
K=/root/openwrt/build_dir/target-mips_24kc_musl/linux-realtek_rtl960x/rtl8192cd/rtl8192cd.ko
T=/root/openwrt/build_dir/target-mips_24kc_musl/root-realtek/lib/modules/6.18.55/rtl8192cd.ko
S=/root/openwrt/staging_dir/target-mips_24kc_musl/root-realtek/lib/modules/6.18.55/rtl8192cd.ko
ls -l "$K"
cp -f "$K" "$S"
cp -f "$K" "$T"
rm -f /root/openwrt/staging_dir/target-mips_24kc_musl/root-realtek/stamp/.kmod-rtl8192cd_installed
ls -l "$T" "$S"
