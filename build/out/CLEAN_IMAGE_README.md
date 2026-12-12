# YHGW OpenWrt 全新可分发镜像（去密码版）

## 这是什么

`yhgw-openwrt-clean.img` 是从首发设备验证可用的系统里导出的 **`rootfs_data`（overlay）分区镜像**，已清除所有个人化配置，别人拿到后配合本项目的 initramfs 内核即可直接得到一套"和首发机一样"的可用系统。

- 文件：`yhgw-openwrt-clean.img`
- 大小：9,437,184 字节（9 MB）
- MD5：`d920638445b3cb8a5d4dd0642eee8f00`
- 文件系统：ext2/ext4，卷标 `rootfs_data`，overlayfs 结构（数据在 `upper/`）

## 已清除的个人化信息

| 项目 | 处理 |
|---|---|
| root 密码 `********` | 已清空（`shadow` 中 root 密码字段为空，首次登录无密码，请立即设置） |
| 密码备份 `shadow-` / `passwd-` | 已删除 |
| `urandom.seed` / 测试残留 | 已删除 |
| 首发机 LAN IP `10.0.0.222` + gateway + 固定 IPv6 + DNS | 已恢复为标准 `192.168.1.1/24` |
| `board.json` 0 字节（会导致 LuCI 报 JSON 错误） | 已写入合法 498 字节版本 |

## 已保留的修复（本项目核心）

- `upper/lib/modules/6.18.55/rtl8192cd.ko`：FT panic 修复驱动（3.6 MB）
- `upper/etc/init.d/wifi-kzs` + `rc.d/S99wifi-kzs`：2.4G WiFi 开机自启
- `upper/etc/board.json`：合法 board.json（LuCI 正常）
- apk 源配置、LuCI、firewall4/nftables 等全部既有配置

## 首次使用

1. 按本项目 README 的"内存启动"流程，用 `openwrt-realtek-rtl960x-youhua_yhgw-initramfs-kernel-ftfix.bin` 启动到 OpenWrt。
2. 把本镜像写入 `rootfs_data` 分区（设备上对应 mtd8 / `0x2100000` 起 9MB）：
   ```sh
   # 在设备上，先把本镜像传到 /tmp（HTTP/TFTP 均可）
   cd /tmp
   wget http://<PC_IP>:8000/yhgw-openwrt-clean.img -O clean.img
   # 确认分区后写入（务必先自行核对 mtdparts！）
   dd if=clean.img of=/dev/mtdblock8 bs=64k conv=fsync
   reboot
   ```
   > ⚠️ 分区号/偏移因设备而异，写入前务必用 `cat /proc/mtd` 和 `dmesg` 核对，`rootfs_data` 必须是 9MB 那个分区。错误写入会破坏双系统备份分区。
3. 重启后：LAN IP `192.168.1.1`，root **无密码** → 登录后第一件事 `passwd` 设置密码。

## 已知限制

- 这是 overlay 镜像，不含内核，必须配合本项目 initramfs 内核使用；不能单独当 sysupgrade 包刷。
- `squashfs-sysupgrade.bin` 仍是实验性刷机包，README 标注"暂不建议直接写入 Flash"。
- 5G 按原设计不启 AP；Wi-Fi 默认由 wifi-kzs 启动（SSID 由脚本 MIB 配置决定）。
