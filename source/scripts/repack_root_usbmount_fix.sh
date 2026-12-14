#!/bin/bash
# 在成品 root.bin 基础上注入 usbmountd 挂载状态判断修复（行首匹配 ^dev）。
# 保留已固化的 2.4G WiFi / DHCP / overlay / USB host / PHY 驱动等全部既有修复，只替换 /usr/sbin/usbmountd。
# 必须在 WSL 里运行：bash source/scripts/repack_root_usbmount_fix.sh
set -e

D=/mnt/c/Users/Km070/WorkBuddy/temp_20261204_01
ROOT=$D/firmware/root.bin
FIXSRC=$D/build/usb_tools/usbmountd
W=/tmp/rootusbmountfix

rm -rf "$W"
mkdir -p "$W"
unsquashfs -q -d "$W/rootfs" "$ROOT"

# 修复版守护脚本：grep -q "^$dev " 匹配 /proc/mounts 行首设备，避免重复挂载刷屏
cp -f "$FIXSRC" "$W/rootfs/usr/sbin/usbmountd"
chmod 755 "$W/rootfs/usr/sbin/usbmountd"

# 按原参数重打包 squashfs（xz / 262144 / all-root / no-xattrs）
mksquashfs "$W/rootfs" "$W/new_root.bin" -comp xz -b 262144 -noappend -no-xattrs -all-root >/dev/null 2>&1

# 同步到两处发布/构建目录
cp -f "$W/new_root.bin" "$D/firmware/root.bin"
cp -f "$W/new_root.bin" "$D/build/out/full-flash/root.bin"

echo "=== root.bin repacked for usbmountd fix ==="
md5sum "$D/firmware/root.bin" "$D/build/out/full-flash/root.bin"
echo "--- verify usbmountd in image ---"
unsquashfs -cat "$D/firmware/root.bin" usr/sbin/usbmountd 2>/dev/null | grep -n 'grep -q'
