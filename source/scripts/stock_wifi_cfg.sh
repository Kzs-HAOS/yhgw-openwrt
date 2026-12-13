#!/bin/bash
R=/root/rtl/rootfs
echo '=== stock scripts referencing rtl8192cd'
grep -rla 'rtl8192cd' "$R/etc" "$R/usr" "$R/bin" "$R/sbin" "$R/lib" 2>/dev/null | head -20
echo '=== module options / wireless config files'
find "$R/etc" "$R/lib" -maxdepth 4 \( -iname '*8192*' -o -iname '*wireless*' -o -iname '*wlan*' -o -iname '*.dat' \) 2>/dev/null | head -30
echo '=== source module params'
grep -rn 'module_param' /root/openwrt/package/kernel/rtl8192cd/src | head -20
