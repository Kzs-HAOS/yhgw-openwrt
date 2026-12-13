#!/bin/bash
S=/root/openwrt/package/kernel/rtl8192cd/src
echo '=== SIOCSIWPRIV / ioctl 注册'
grep -rn 'SIOCSIWPRIV\|ndo_do_ioctl\|wireless_handlers\|iw_handler_def' "$S" | head -20
echo '=== set_mib 解析入口'
grep -rn 'set_mib\|mib_ioctl' "$S"/8192cd_ioctl.c | head -20
