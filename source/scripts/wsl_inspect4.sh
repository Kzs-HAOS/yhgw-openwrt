#!/usr/bin/env bash
f=/root/openwrt/package/kernel/rtl8192cd/src/8192cd_cfg80211.c
echo "== get_channel"
grep -n -A30 '^static int realtek_cfg80211_get_channel' "$f"
echo "== set_band"
grep -n -A45 '^static void realtek_set_band\|^static int realtek_set_band' "$f" | head -60
echo "== init signature"
sed -n '8425,8440p' "$f"
echo "== idx in rtknl"
grep -n 'int idx' /root/openwrt/package/kernel/rtl8192cd/src/8192cd_cfg80211.h | head
