#!/bin/bash
# 清理 Windows PATH，避免 host 工具冲突
export PATH=/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin
cd /root/openwrt || exit 1
grep -q "src-git luci " feeds.conf || echo "src-git luci https://gh-proxy.com/https://github.com/openwrt/luci.git;master" >> feeds.conf
./scripts/feeds update luci > /root/feeds_luci.log 2>&1
./scripts/feeds install -a -p luci >> /root/feeds_luci.log 2>&1
grep -q "CONFIG_PACKAGE_luci=y" .config || echo "CONFIG_PACKAGE_luci=y" >> .config
make defconfig >/dev/null 2>&1
echo "LUCI_CFG:"; grep -E "^CONFIG_PACKAGE_luci=y|^CONFIG_PACKAGE_luci-base" .config | head -3
rm -f build.log
make -j"$(nproc)" V=s > build.log 2>&1
echo "EXIT=$?" >> build.log
tail -3 build.log
