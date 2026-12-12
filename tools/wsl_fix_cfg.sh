#!/bin/bash
cd /root/openwrt || exit 1
sed -i 's/^# CONFIG_TARGET_realtek_rtl960x_DEVICE_youhua_yhgw is not set$/CONFIG_TARGET_realtek_rtl960x_DEVICE_youhua_yhgw=y/' .config
make defconfig >/dev/null 2>&1
grep -E "DEVICE_youhua_yhgw|PACKAGE_kmod-net-dsa|PACKAGE_kmod-rtw88" .config
