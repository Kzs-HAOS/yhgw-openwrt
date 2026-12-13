#!/bin/bash
# 在 root.bin (squashfs rootfs) 里固化 dnsmasq，解决 WiFi 连上拿不到 IP 的问题
# 必须在 WSL 里跑：bash tools/rebuild_root_dhcp.sh
set -e
D=/mnt/c/Users/Km070/WorkBuddy/temp_20261204_01
W=/tmp/rbfinal
SRC=/root/openwrt/build_dir/target-mips_24kc_musl/dnsmasq-nodhcpv6/dnsmasq-2.93/ipkg-mips_24kc/dnsmasq/etc/init.d/dnsmasq

rm -rf "$W"
mkdir -p "$W"
unsquashfs -d "$W/rootfs" "$D/build/out/full-flash/root.bin" >/dev/null 2>&1
echo "解包完成, files=$(find "$W/rootfs" -type f | wc -l)"

# 1) dnsmasq 二进制（构建树产物，链接库与固件一致）
cp "$D/build/out/full-flash/dnsmasq.bin" "$W/rootfs/usr/sbin/dnsmasq"
chmod 755 "$W/rootfs/usr/sbin/dnsmasq"

# 2) init 脚本，改为 root 运行（固件无 dnsmasq 用户）
cp "$SRC" "$W/rootfs/etc/init.d/dnsmasq"
sed -i 's#chown dnsmasq:dnsmasq /var/run/dnsmasq#chown root:root /var/run/dnsmasq#' "$W/rootfs/etc/init.d/dnsmasq"
sed -i 's#xappend "--user=dnsmasq"#xappend "--user=root"#' "$W/rootfs/etc/init.d/dnsmasq"
sed -i 's#xappend "--group=dnsmasq"#xappend "--group=root"#' "$W/rootfs/etc/init.d/dnsmasq"
chmod 755 "$W/rootfs/etc/init.d/dnsmasq"
echo "init 补丁 $(grep -cE 'chown root|--user=root|--group=root' "$W/rootfs/etc/init.d/dnsmasq") 处"

# 3) DHCP/UCI 配置
cat > "$W/rootfs/etc/config/dhcp" <<'EOF'
config dnsmasq
	option domainneeded '1'
	option localise_queries '1'
	option rebind_protection '1'
	option local '/lan/'
	option domain 'lan'
	option expandhosts '1'
	option authoritative '1'
	option leasefile '/tmp/dhcp.leases'
	option resolvfile '/tmp/resolv.conf.auto'

config dhcp 'lan'
	option interface 'lan'
	option start '100'
	option limit '150'
	option leasetime '12h'
	option dhcpv4 'server'
EOF

# 4) 开机自启
ln -sf ../init.d/dnsmasq "$W/rootfs/etc/rc.d/S50dnsmasq"
ln -sf ../init.d/dnsmasq "$W/rootfs/etc/rc.d/K50dnsmasq"

# 5) sysupgrade 保留配置
mkdir -p "$W/rootfs/lib/upgrade/keep.d"
echo '/etc/config/dhcp' > "$W/rootfs/lib/upgrade/keep.d/dnsmasq"

# 6) 重打包（参数与原一致: xz / 262144 / all-root）
mksquashfs "$W/rootfs" "$W/new_root.bin" -comp xz -b 262144 -noappend -no-xattrs -all-root >/dev/null 2>&1
cp "$W/new_root.bin" "$D/build/out/full-flash/root.bin"

echo "=== 完成 ==="
ls -l "$D/build/out/full-flash/root.bin"
md5sum "$D/build/out/full-flash/root.bin"
unsquashfs -l "$D/build/out/full-flash/root.bin" 2>/dev/null | grep -E 'usr/sbin/dnsmasq|etc/config/dhcp|rc.d/S50dnsmasq'
