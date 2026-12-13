#!/bin/bash
S=/root/openwrt/package/kernel/rtl8192cd/src
echo '=== osdep 9760-9800'
sed -n '9755,9800p' "$S"/8192cd_osdep.c
echo '=== osdep 16540-16580'
sed -n '16535,16580p' "$S"/8192cd_osdep.c
echo '=== cfg80211 8640-8680'
sed -n '8630,8680p' "$S"/8192cd_cfg80211.c
