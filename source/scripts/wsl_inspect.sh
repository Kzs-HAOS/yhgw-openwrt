#!/usr/bin/env bash
set -u
cd ~/openwrt || exit 1
echo '== subtarget files =='
ls target/linux/realtek/rtl960x/
echo '== rtl960x/Makefile =='
cat target/linux/realtek/rtl960x/Makefile
echo '== target.mk =='
cat target/linux/realtek/rtl960x/target.mk
echo '== image/rtl960x.mk =='
cat target/linux/realtek/image/rtl960x.mk 2>/dev/null
echo '== dts list =='
ls target/linux/realtek/dts/
echo '== Makefile target list =='
grep -n rtl960 -A3 -B3 target/linux/realtek/Makefile
