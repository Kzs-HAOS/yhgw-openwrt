#!/bin/bash
set -e
cd /root/openwrt
mkdir -p files/lib/firmware/rtlwifi
cp /root/gpl_src/rtl8192Efw.bin files/lib/firmware/rtlwifi/rtl8192eefw.bin
ls -l files/lib/firmware/rtlwifi/rtl8192eefw.bin
grep -q '^CONFIG_PACKAGE_kmod-rtl8192ee=y' .config || echo 'CONFIG_PACKAGE_kmod-rtl8192ee=y' >> .config
grep -q '^CONFIG_PACKAGE_kmod-rtlwifi=y' .config || echo 'CONFIG_PACKAGE_kmod-rtlwifi=y' >> .config
grep -q '^CONFIG_PACKAGE_kmod-rtlwifi-pci=y' .config || echo 'CONFIG_PACKAGE_kmod-rtlwifi-pci=y' >> .config
grep -q '^CONFIG_PACKAGE_kmod-rtlwifi-btcoexist=y' .config || echo 'CONFIG_PACKAGE_kmod-rtlwifi-btcoexist=y' >> .config
make defconfig > /root/defconfig.log 2>&1
grep -n 'kmod-rtl8192ee\|kmod-rtlwifi' .config | head
echo DEFCONFIG_OK
