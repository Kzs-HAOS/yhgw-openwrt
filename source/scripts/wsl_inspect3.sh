#!/usr/bin/env bash
f=/root/openwrt/package/kernel/rtl8192cd/src/8192cd_cfg80211.c
echo "== top-level funcs 8200-8520"
awk 'NR>=8200 && NR<=8520 && /^[A-Za-z_].*\(/ {print NR": "$0}' "$f"
echo "== set_channel refs"
grep -n 'set_channel\|set_channel_with_self_acs' "$f" | head -20
echo "== start_ap"
grep -n -A40 '^static int realtek_start_ap' "$f" | head -60
