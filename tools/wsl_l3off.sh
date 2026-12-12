#!/usr/bin/env bash
cd ~/openwrt || exit 1
CFG=target/linux/realtek/rtl960x/config-6.18
LINE='# CONFIG_NET_DSA_RTL83XX_RTL930X_L3_OFFLOAD is not set'
grep -qF "$LINE" "$CFG" || echo "$LINE" >> "$CFG"
tail -4 "$CFG"
