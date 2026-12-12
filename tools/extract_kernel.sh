#!/bin/bash
set -e
export PATH=/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin
cd /tmp
rm -rf yhgw_su2
mkdir yhgw_su2
cd yhgw_su2
tar xf /root/openwrt/bin/targets/realtek/rtl960x/openwrt-realtek-rtl960x-youhua_yhgw-squashfs-sysupgrade.bin
ls -l sysupgrade-youhua_yhgw/
cp -f sysupgrade-youhua_yhgw/kernel /mnt/c/Users/Km070/Documents/Trae-CN/temp_20261204_01/dumps/kernel-youhua.bin
md5sum /mnt/c/Users/Km070/Documents/Trae-CN/temp_20261204_01/dumps/kernel-youhua.bin
stat -c '%s' /mnt/c/Users/Km070/Documents/Trae-CN/temp_20261204_01/dumps/kernel-youhua.bin
