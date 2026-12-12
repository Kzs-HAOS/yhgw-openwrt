#!/bin/bash
# 生成"别人直接能用"的全新可分发镜像：
#   去掉 root 密码 / 个人网络配置 / 备份文件 / 随机种子
#   保留 FT fix 驱动 + wifi-kzs + board.json + LuCI 等全部修复
set -e

SRC="/mnt/c/Users/Km070/WorkBuddy/temp_20261204_01/dumps/backup_20261209/mtd8_fixed_ftfix.img"
OUT="/mnt/c/Users/Km070/WorkBuddy/temp_20261204_01/build/out/yhgw-openwrt-clean.img"
WORK="/tmp/cleanimg_work"
MNT="/tmp/cleanimg_mnt"

# 1) 复制工作副本（绝不改原备份）
cp -f "$SRC" "$WORK"

# 2) e2fsck 先修复
e2fsck -fy "$WORK" >/dev/null 2>&1 || true

# 3) 挂载
mkdir -p "$MNT"
umount "$MNT" 2>/dev/null || true
mount -o loop "$WORK" "$MNT"

ETC="$MNT/upper/etc"

# 4) 清空 root 密码（首次启动无密码登录，然后自行设置）
sed -i 's/^root:[^:]*:/root::/' "$ETC/shadow"

# 5) 删除密码备份 / 随机种子 / 测试残留
rm -f "$ETC/shadow-" "$ETC/passwd-" "$ETC/urandom.seed" \
      "$ETC/testwrite.txt" "$MNT/upper/.wr_test"

# 6) 恢复标准网络配置（去掉首发机的 10.0.0.222 / gateway / 固定 IPv6 / DNS）
cat > "$ETC/config/network" <<'EOF'

config interface 'loopback'
	option device 'lo'
	option proto 'static'
	list ipaddr '127.0.0.1/8'

config globals 'globals'
	option ula_prefix 'fd00:dead:beef::/48'

config device 'switch'
	option name 'switch'
	option type 'bridge'
	list ports 'lan1'
	list ports 'lan2'
	list ports 'lan3'
	list ports 'lan4'

config interface 'lan'
	option device 'switch'
	option proto 'static'
	option ipaddr '192.168.1.1'
	option netmask '255.255.255.0'
EOF

# 7) WiFi 恢复默认（已是 ssid OpenWrt / 禁用），保持不动

# 8) 同步落盘并卸载
sync
umount "$MNT"

# 9) 最终 e2fsck + 写回目标
e2fsck -fy "$WORK" >/dev/null 2>&1 || true
cp -f "$WORK" "$OUT"

echo "CLEAN_IMAGE=$OUT"
echo "SIZE=$(stat -c%s "$OUT")"
md5sum "$OUT"
