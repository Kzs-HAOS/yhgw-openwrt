#!/usr/bin/env bash
cd ~/openwrt || exit 1
echo '== realtek/image/Makefile =='
cat target/linux/realtek/image/Makefile
echo '== realtek/Makefile =='
cat target/linux/realtek/Makefile
echo '== DTS refs in image.mk =='
grep -n 'DTS' include/image.mk | head -30
echo '== target dts dir =='
ls target/linux/realtek/dts/
