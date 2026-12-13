#!/usr/bin/env bash
set -eu
cd /root/openwrt
export PATH=/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin
export FORCE_UNSAFE_CONFIGURE=1
for s in kmod-rtl8192ee kmod-rtlwifi kmod-rtlwifi-pci kmod-rtlwifi-btcoexist \
         kmod-rtw88 kmod-rtw88-pci kmod-rtw88-8822b kmod-rtw88-8822be; do
  sed -i "s/^CONFIG_PACKAGE_$s=y/# CONFIG_PACKAGE_$s is not set/" .config
done
sed -i 's/^# CONFIG_PACKAGE_wpad-basic-mbedtls is not set/CONFIG_PACKAGE_wpad-basic-mbedtls=y/' .config
make defconfig >/dev/null 2>&1
grep -E 'CONFIG_PACKAGE_kmod-rtl8192cd|CONFIG_PACKAGE_kmod-rtl8192ee|CONFIG_PACKAGE_kmod-rtw88-8822be|CONFIG_PACKAGE_wpad-basic-mbedtls|CONFIG_PACKAGE_kmod-rtlwifi=' .config
