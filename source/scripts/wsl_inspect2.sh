#!/usr/bin/env bash
set -u
cd ~/openwrt || exit 1
echo '== initramfs macros in include/image.mk =='
grep -n 'Initramfs\|initramfs' include/image.mk | head -30
echo '== realtek image Makefile =='
sed -n '1,80p' target/linux/realtek/image/Makefile
