#!/bin/bash
S=/root/openwrt/package/kernel/rtl8192cd/src
echo '=== wireless_handlers 赋值位置'
grep -n 'wireless_handlers' "$S"/8192cd_cfg80211.c "$S"/*.c 2>/dev/null | head
echo '=== wiphy_register 位置'
grep -rn 'wiphy_register\|register_netdev\|register_netdevice' "$S"/8192cd_cfg80211.c | head
echo '=== 9770-9800'
sed -n '9770,9800p' "$S"/8192cd_cfg80211.c
echo '=== 16545-16585'
sed -n '16545,16585p' "$S"/8192cd_cfg80211.c
