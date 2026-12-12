#!/bin/bash
S=/root/openwrt/package/kernel/rtl8192cd/src
echo '=== files'; ls "$S" | head -30
echo '=== Makefile LED/8822 bits'
grep -nE 'led|LED|8822' "$S/Makefile" | head -30
echo '=== config defines'
grep -nE 'CONFIG_WLAN_HAL_8822BE|RTL8192CD_LED|RTLWIFINIC_GPIO|SWGPIO' "$S"/*.h "$S"/*.c 2>/dev/null | head -20
