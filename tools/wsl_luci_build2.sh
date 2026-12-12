#!/bin/bash
export PATH=/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin
cd /root/openwrt || exit 1
grep -q "src-git packages " feeds.conf || echo "src-git packages https://gh-proxy.com/https://github.com/openwrt/packages.git;master" >> feeds.conf
./scripts/feeds update packages > /root/feeds_pkg.log 2>&1
./scripts/feeds install cgi-io >> /root/feeds_pkg.log 2>&1
tail -2 /root/feeds_pkg.log
make defconfig >/dev/null 2>&1
rm -f build.log
make -j"$(nproc)" V=s > build.log 2>&1
echo "EXIT=$?" >> build.log
tail -3 build.log
ls -l --time-style=+%H:%M bin/targets/realtek/rtl960x/openwrt-realtek-rtl960x-youhua_yhgw-initramfs-kernel.bin
