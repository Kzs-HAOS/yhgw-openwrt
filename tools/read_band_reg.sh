#!/bin/bash
F=/root/openwrt/package/kernel/rtl8192cd/src/8192cd_cfg80211.c
echo '=== 8500-8600 频段注册 ==='
sed -n '8500,8600p' "$F"
echo '=== 4760-5020 start_ap 频段 ==='
sed -n '4760,4800p' "$F"
sed -n '4960,5020p' "$F"
