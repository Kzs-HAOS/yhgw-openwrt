#!/usr/bin/env bash
set -eu
W=/mnt/c/Users/Km070/Documents/Trae-CN/temp_20261204_01/tools
cp "$W/rtl8192cd-package-Makefile" /root/openwrt/package/kernel/rtl8192cd/Makefile
cd /root/openwrt
grep -q '^CONFIG_PACKAGE_kmod-rtl8192cd=y' .config || echo 'CONFIG_PACKAGE_kmod-rtl8192cd=y' >> .config
export PATH=/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin
export FORCE_UNSAFE_CONFIGURE=1
make defconfig > /tmp/defconfig.log 2>&1 || tail -20 /tmp/defconfig.log
grep -n 'CONFIG_PACKAGE_kmod-rtl8192cd' .config
