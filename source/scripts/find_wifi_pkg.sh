#!/bin/bash
# 查找 OpenWrt 中 rtl8192cd 包源码与 LED 编译配置
D=$(find /root/openwrt/build_dir -maxdepth 4 -type d -name '*rtl8192cd*' 2>/dev/null | head -3)
for d in $D; do echo "=== $d"; ls "$d" | head; done
echo '=== find package dirs'
find /root/openwrt/package /root/openwrt/feeds -maxdepth 4 -type d -name '*8192*' 2>/dev/null | head
