#!/bin/bash
S=/root/openwrt/package/kernel/rtl8192cd/src
echo '=== 频段注册'
grep -rn 'IEEE80211_BAND_2GHZ\|IEEE80211_BAND_5GHZ\|bands\[' "$S" | head -25
echo '=== 默认 phyBandSelect 赋值'
grep -rn 'phyBandSelect *=' "$S" | grep -v '==' | head -20
echo '=== set_mib 字符串表'
grep -rn '"phyBandSelect"' "$S" | head -10
