#!/usr/bin/env bash
cd ~/openwrt || exit 1
echo '== rtl960x dir =='
ls target/linux/realtek/rtl960x/
echo '== DSA/SWITCH config in config-6.18 =='
grep -nE 'NET_DSA|RTL83|RTL8|SWITCH|MDIO|PHYLIB|PHY_REALTEK' target/linux/realtek/rtl960x/config-6.18
echo '== files-6.18 tree (dsa/ethernet) =='
find target/linux/realtek/files* -path '*dsa*' -o -path '*ethernet*' 2>/dev/null | head -20
echo '== patches mentioning rtl960x dsa =='
ls target/linux/realtek/patches-6.18/ 2>/dev/null | head -30
echo '== kmod dsa packages =='
ls package/kernel/linux/modules/ | head
grep -rn 'rtl83\|rtl930\|rtl960' package/kernel/linux/modules/netdevices.mk | head -10
