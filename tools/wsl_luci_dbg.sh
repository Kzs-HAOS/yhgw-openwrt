#!/bin/bash
cd /root/openwrt || exit 1
echo "== feeds:"; ls feeds 2>/dev/null
echo "== luci in .config:"; grep -c "PACKAGE_luci" .config
echo "== defconfig:"; make defconfig 2>&1 | tail -3
echo "== after:"; grep -E "^CONFIG_PACKAGE_luci" .config
echo "== image cfg:"; grep -E "^CONFIG_TARGET.*DEVICE.*YHGW" .config
