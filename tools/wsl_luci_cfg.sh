#!/bin/bash
cd /root/openwrt || exit 1
grep -q "CONFIG_PACKAGE_luci=y" .config || echo "CONFIG_PACKAGE_luci=y" >> .config
make defconfig >/dev/null 2>&1
grep -E "^CONFIG_PACKAGE_luci" .config
