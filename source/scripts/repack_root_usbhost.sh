#!/bin/bash
# 在当前 root.bin 基础上更新 RTL9607C USB PHY 驱动并设置开机自加载。
# 保留已固化的 2.4G WiFi / DHCP / overlay / USB 挂载工具修复，只替换 USB host 相关部分。
# 必须在 WSL 里运行：bash source/scripts/repack_root_usbhost.sh
set -e

D=/mnt/c/Users/Km070/WorkBuddy/temp_20261204_01
ROOT=$D/build/out/full-flash/root.bin
W=/tmp/rootusbhost
KO=/root/openwrt/staging_dir/target-mips_24kc_musl/root-realtek/lib/modules/6.18.55/rtl9607c-usb.ko

rm -rf "$W"
mkdir -p "$W"
unsquashfs -d "$W/rootfs" "$ROOT" >/dev/null 2>&1

# 1) 换成新内核编译出来的 PHY/host 初始化模块（vermagic 必须与新 kernel 一致）
cp -f "$KO" "$W/rootfs/lib/modules/6.18.55/rtl9607c-usb.ko"
chmod 644 "$W/rootfs/lib/modules/6.18.55/rtl9607c-usb.ko"

# 2) kmodloader 开机自动加载；DTS 里的 usb-host@0 会触发 OHCI/EHCI platform 驱动绑定
mkdir -p "$W/rootfs/etc/modules.d"
printf 'rtl9607c-usb\n' > "$W/rootfs/etc/modules.d/20-rtl9607c-usb"
chmod 644 "$W/rootfs/etc/modules.d/20-rtl9607c-usb"

# 3) 确保 U 盘挂载守护仍在自启链里（原 root.bin 已有，这里只做幂等补全）
if [ -f "$W/rootfs/etc/init.d/usb-mount" ]; then
    chmod 755 "$W/rootfs/etc/init.d/usb-mount"
    mkdir -p "$W/rootfs/etc/rc.d"
    ln -sfn ../init.d/usb-mount "$W/rootfs/etc/rc.d/S94usb-mount"
fi

# 4) 按原参数重打包 squashfs
mksquashfs "$W/rootfs" "$W/new_root.bin" -comp xz -b 262144 -noappend -no-xattrs -all-root >/dev/null 2>&1
cp -f "$W/new_root.bin" "$ROOT"

echo "=== root.bin repacked for USB host ==="
ls -l "$ROOT"
md5sum "$ROOT"
echo "--- checks ---"
unsquashfs -l "$ROOT" 2>/dev/null | grep -E 'lib/modules/6\.18\.55/rtl9607c-usb\.ko|etc/modules\.d/20-rtl9607c-usb|etc/init\.d/usb-mount|rc\.d/S94usb-mount'
