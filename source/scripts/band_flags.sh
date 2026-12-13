#!/bin/bash
S=/root/openwrt/package/kernel/rtl8192cd/src
echo '=== band_2gig/band_5gig 赋值'
grep -rn 'band_2gig\|band_5gig' "$S" | head -30
echo '=== 可能是模块参数'
grep -rn 'module_param' "$S" | head -20
