#!/bin/bash
set -e
export PATH=/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin
cd /root/openwrt
for s in CONFIG_PACKAGE_kmod-fs-f2fs CONFIG_PACKAGE_f2fs-tools CONFIG_PACKAGE_f2fsck; do
	grep -q "^$s=y" .config || echo "$s=y" >> .config
done
make defconfig > /tmp/defconfig.log 2>&1
grep -E 'F2FS|f2fs' .config | head
make -j8 > /tmp/build18.log 2>&1
echo BUILD_EXIT=$?
tail -n 3 /tmp/build18.log
ls -l bin/targets/realtek/rtl960x/*youhua_yhgw*
cd /tmp
rm -rf yhgw_su5
mkdir yhgw_su5
cd yhgw_su5
tar xf /root/openwrt/bin/targets/realtek/rtl960x/openwrt-realtek-rtl960x-youhua_yhgw-squashfs-sysupgrade.bin
ls -l sysupgrade-youhua_yhgw/
cp -f sysupgrade-youhua_yhgw/kernel /mnt/c/Users/Km070/Documents/Trae-CN/temp_20261204_01/dumps/kernel-youhua.bin
cp -f sysupgrade-youhua_yhgw/root /mnt/c/Users/Km070/Documents/Trae-CN/temp_20261204_01/dumps/rootfs-youhua.bin
md5sum /mnt/c/Users/Km070/Documents/Trae-CN/temp_20261204_01/dumps/kernel-youhua.bin /mnt/c/Users/Km070/Documents/Trae-CN/temp_20261204_01/dumps/rootfs-youhua.bin
