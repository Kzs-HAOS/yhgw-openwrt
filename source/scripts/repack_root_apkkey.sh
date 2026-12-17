#!/bin/bash
# 在成品 root.bin 基础上固化 OpenWrt 官方 apk 签名公钥，使 apk 访问官方源
# 不再需要 --allow-untrusted。同时清理旧格式 repositories（避免 wget error 8）。
# 保留此前已固化的一切（WiFi/DHCP/overlay/USB/argon/AGH/wifi-kzs）。
# 必须在 WSL 里运行： bash source/scripts/repack_root_apkkey.sh
set -e

D=/mnt/c/Users/Km070/WorkBuddy/temp_20261204_01
ROOT=$D/firmware/root.bin
# 公钥随仓库分发（source/apk-keys/），回退到构建环境 /root
if [ -f "$D/source/apk-keys/openwrt-snapshots.pem" ]; then
  KEY=$D/source/apk-keys/openwrt-snapshots.pem
else
  KEY=/root/openwrt-snapshots.pem
fi
W=/tmp/rootapkkey

rm -rf "$W"
mkdir -p "$W"
unsquashfs -q -d "$W/rootfs" "$ROOT"

# 1) 官方签名公钥
mkdir -p "$W/rootfs/etc/apk/keys"
cp -f "$KEY" "$W/rootfs/etc/apk/keys/openwrt-snapshots.pem"
chmod 644 "$W/rootfs/etc/apk/keys/openwrt-snapshots.pem"

# 2) 主 repositories 旧格式(无 .adb)会让 apk v3 去拉 APKINDEX.tar.gz -> error 8。
#    distfeeds.list 已是正确的新格式，故主文件改为仅注释说明。
cat > "$W/rootfs/etc/apk/repositories" <<'EOF'
# Managed by /etc/apk/repositories.d/distfeeds.list (apk v3, packages.adb).
# Do not add bare directory URLs here; apk v3 will try legacy APKINDEX.tar.gz.
EOF

# 3) distfeeds 缺 luci，补到 customfeeds（sysupgrade 不覆盖此文件）
mkdir -p "$W/rootfs/etc/apk/repositories.d"
CF="$W/rootfs/etc/apk/repositories.d/customfeeds.list"
grep -q 'luci/packages.adb' "$CF" 2>/dev/null || \
  echo 'https://downloads.openwrt.org/snapshots/packages/mips_24kc/luci/packages.adb' >> "$CF"

# 按原参数重打包 squashfs
mksquashfs "$W/rootfs" "$W/new_root.bin" -comp xz -b 262144 -noappend -no-xattrs -all-root >/dev/null 2>&1

# 同步到发布/构建目录
cp -f "$W/new_root.bin" "$D/firmware/root.bin"
[ -f "$D/build/out/full-flash/root.bin" ] && cp -f "$W/new_root.bin" "$D/build/out/full-flash/root.bin"

echo "=== root.bin repacked: official apk key + clean repos ==="
md5sum "$D/firmware/root.bin"
echo "--- verify key in image ---"
unsquashfs -cat "$D/firmware/root.bin" etc/apk/keys/openwrt-snapshots.pem 2>/dev/null | head -3
echo "--- verify repos in image ---"
unsquashfs -cat "$D/firmware/root.bin" etc/apk/repositories 2>/dev/null | head -3
