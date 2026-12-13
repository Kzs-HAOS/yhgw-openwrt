#!/usr/bin/env bash
cd ~/openwrt || exit 1
echo '== rtl83xx dsa files =='
ls target/linux/realtek/files-6.18/drivers/net/dsa/rtl83xx/
echo '== dsa Kconfig symbols =='
grep -rn 'config RTL83\|config NET_DSA_RTL' target/linux/realtek/files-6.18/drivers/net/dsa/rtl83xx/Kconfig 2>/dev/null | head
echo '== rtl838x target config dsa =='
grep -nE 'NET_DSA|RTL838X|RTL930X' target/linux/realtek/rtl838x/config-6.18 | head -10
echo '== wifi kmods 8822 =='
grep -rn '8822' package/kernel/linux/modules/*.mk | head -10
echo '== firmware 8822 =='
grep -rln 'rtl8822befw\|8822be' package/firmware/ 2>/dev/null | head -5
echo '== tag_otto in net/dsa makefile =='
grep -n 'otto' $(echo build_dir/target-mips_24kc_musl/linux-realtek_rtl960x/linux-*)/net/dsa/Makefile
