#!/bin/bash
S=/root/openwrt/package/kernel/rtl8192cd/src
echo '=== xcap/ther 默认值'
grep -rn 'xcap\|\.ther' "$S"/8192cd_ioctl.c | head -20
echo '=== para file 读取路径'
grep -rn 'PHY_ConfigTXPwrTrackingWithParaFile\|read_bytes' "$S" | head -10
echo '=== default mib 表片段'
sed -n '3535,3575p' "$S"/8192cd_ioctl.c
