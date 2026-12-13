#!/usr/bin/env bash
cd ~/openwrt || exit 1
CFG=target/linux/realtek/rtl960x/config-6.18
grep -v '^# CONFIG_NET_RTL838X is not set$' "$CFG" | grep -v '^# CONFIG_RTL838X is not set$' > "$CFG.new"
mv "$CFG.new" "$CFG"
grep -n 'RTL838X' "$CFG"
