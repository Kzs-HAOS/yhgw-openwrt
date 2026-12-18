#!/bin/bash
# 在成品 root.bin 基础上注入 5G WiFi 启用脚本（/etc/init.d/wifi-kzs）。
# 保留已固化的 2.4G WiFi / DHCP / overlay / USB / usbmountd 修复，只替换 wifi-kzs。
# 必须在 WSL 里运行：bash source/scripts/repack_root_wifi5g.sh
set -e

D=/mnt/c/Users/Km070/WorkBuddy/temp_20261204_01
ROOT=$D/firmware/root.bin
FIXSRC=$D/source/scripts/wifi-kzs-dualband.init
W=/tmp/rootwifi5g

rm -rf "$W"
mkdir -p "$W"
unsquashfs -q -d "$W/rootfs" "$ROOT"

# 增强版 wifi-kzs：2.4G 原样 + 追加 5G (kzs-5g / ch36) hostapd + 桥接
cp -f "$FIXSRC" "$W/rootfs/etc/init.d/wifi-kzs"
chmod 755 "$W/rootfs/etc/init.d/wifi-kzs"

# 按原参数重打包 squashfs
mksquashfs "$W/rootfs" "$W/new_root.bin" -comp xz -b 262144 -noappend -no-xattrs -all-root >/dev/null 2>&1

# 同步到两处发布/构建目录
cp -f "$W/new_root.bin" "$D/firmware/root.bin"
cp -f "$W/new_root.bin" "$D/build/out/full-flash/root.bin"

echo "=== root.bin repacked for 5G WiFi ==="
md5sum "$D/firmware/root.bin" "$D/build/out/full-flash/root.bin"
echo "--- verify wifi-kzs in image ---"
echo "hostapd count: $(unsquashfs -cat "$D/firmware/root.bin" etc/init.d/wifi-kzs 2>/dev/null | grep -c 'hostapd -B')"
echo "kzs-5g count:  $(unsquashfs -cat "$D/firmware/root.bin" etc/init.d/wifi-kzs 2>/dev/null | grep -c 'kzs-5g')"
