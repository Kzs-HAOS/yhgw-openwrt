#!/bin/bash
# 给干净镜像写入合法 board.json（修复 LuCI JSON.parse 报错）
set -e
IMG="/mnt/c/Users/Km070/WorkBuddy/temp_20261204_01/build/out/yhgw-openwrt-clean.img"
MNT="/tmp/bjmnt"
mkdir -p "$MNT"
umount "$MNT" 2>/dev/null || true
mount -o loop "$IMG" "$MNT"
cat > "$MNT/upper/etc/board.json" <<'EOF'
{
	"model": {
		"id": "youhua,yhgw-rtl9607c",
		"name": "Youhua YHGW (RTL9607C)"
	},
	"led": {
		"power": {
			"name": "power",
			"sysfs": "power",
			"default": "1"
		},
		"internet": {
			"name": "internet",
			"sysfs": "internet",
			"type": "netdev",
			"device": "switch",
			"mode": "link tx rx"
		}
	},
	"bridge": {
		"name": "switch"
	},
	"network": {
		"lan": {
			"ports": [
				"lan1",
				"lan2",
				"lan3",
				"lan4",
				"wlan0",
				"wlan1"
			],
			"protocol": "static"
		}
	}
}
EOF
sync
umount "$MNT"
e2fsck -fy "$IMG" >/dev/null 2>&1 || true
echo "board.json fixed, size=$(true)"
md5sum "$IMG"
