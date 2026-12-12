#!/bin/bash
F=/root/openwrt/package/kernel/rtl8192cd/src/8192cd_ioctl.c
grep -n 'CONFIG_RTL_COMAPI_WLTOOLS\|CONFIG_RTL_HOSTAPD_SUPPORT' "$F" | head -20
echo '=== 条件指令 1050-1270 ==='
awk 'NR>=1050 && NR<=1270 && $0 ~ /^#(if|ifdef|ifndef|else|endif)/ {print NR": "$0}' "$F"
