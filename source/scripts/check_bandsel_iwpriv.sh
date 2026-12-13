#!/bin/bash
S=/root/openwrt/package/kernel/rtl8192cd/src
echo '=== phyBandSelect 处理'
grep -rn 'phyBandSelect' "$S" | head -20
echo '=== AP band 选择/默认'
grep -rnE 'WLAN_BAND|band_select|bandSelect|BAND_SELECT|priv->band' "$S"/8192cd_cfg80211.c | head -20
echo '=== wireless-tools 包是否构建 iwpriv'
grep -rn 'iwpriv' /root/openwrt/package/network/utils/wireless-tools/Makefile 2>/dev/null | head
ls /root/openwrt/package/network/utils/wireless-tools 2>/dev/null
