# 友华 YHGW (RTL9607C) OpenWrt 完整刷机包

> 这是**完整可刷**的镜像（修复了 WiFi panic、去掉了密码、自带干净配置）。
> 之前仓库里的 `yhgw-openwrt-clean.img` 只是 overlay 分区，**不能单独刷、刷了起不来**，请忽略它。

## 包内容

| 文件 | 大小 | 说明 | MD5 |
|---|---|---|---|
| `kernel.bin` | 3,676,670 B | Linux 6.18.55 内核 (uImage)，真机验证可启动 | `4130a788d5b056556e26b54e0764c08b` |
| `root.bin` | 5,349,376 B | squashfs rootfs，含 FT fix 驱动 + mibset/hostapd + wifi-kzs + LuCI + 干净配置 | `4fbfbb5550e7782da9bae82d7ccd0893` |

`root.bin` 已内置（别人拿到即开箱可用）：
- **802.11r FT panic 修复驱动** `rtl8192cd.ko`（MD5 `904fbc3d…` 对应版本）
- 2.4G WiFi 开机自启 `wifi-kzs`
- 合法 `board.json`（LuCI 不再报 JSON 错误）
- root **无密码**（首次登录请立即 `passwd` 设置）
- LAN IP `192.168.1.1/24`
- apk 源已修复、argon 主题、LuCI 中文

## 分区映射（关键，务必看懂）

原厂是 A/B 双系统。U-Boot 环境变量已定义好升级命令，我们**只写备用槽 k1/r1**（`sw_active=1`），失败可切回 k0/r0 原厂：

| 内容 | 物理地址 | 大小 | U-Boot 环境变量 |
|---|---|---|---|
| 内核 k1 | `0x1700000` | 4 MB | `fl_kernel2` / `fl_kernel2_sz=0x400000` |
| rootfs r1 | `0x1b00000` | 15 MB | `fl_rootfs2` / `fl_rootfs2_sz=0xf00000` |

U-Boot 已有现成命令：`upk1`（写内核）、`upr1`（写 rootfs），无需记地址。

---

## 方法一：U-Boot + TFTP 刷入（推荐，最可靠）

需要 TTL 串口进 U-Boot。PC 起 TFTP 服务，把本目录两个文件重命名后放到 TFTP 根目录：

```sh
cp kernel.bin uImage      # upk1 命令找文件名 uImage
cp root.bin   rootfs      # upr1 命令找文件名 rootfs
python3 tools/tftp_min.py --root <本目录> --ip 192.168.1.7
```

U-Boot 里（按顺序）：

```
setenv ipaddr 192.168.1.3
setenv serverip 192.168.1.7
run upk1              # TFTP 传 uImage → 校验 CRC → 擦写 k1 (0x1700000)
run upr1              # TFTP 传 rootfs → 校验 CRC → 擦写 r1 (0x1b00000)
setenv sw_active 1
setenv sw_commit 1
saveenv
reset
```

刷完从 k1/r1 启动 OpenWrt。若起不来，改回 `setenv sw_active 0; saveenv; reset` 回到原厂 k0/r0。

---

## 方法二：从原厂系统 telnet 免 TTL 刷入

前提：原厂系统能进 shell（隐藏页 `http://192.168.1.1/bd/modify_hide.asp` 勾选"启用telnet"，此开关重启失效）。

原厂系统里有 `/bin/mtd`、`/bin/flash_erase`、`/bin/nv`（详见 `docs/stock_telnet_and_version_research.md`）。思路：用原厂工具把 kernel/rootfs 写进备用槽，再改 `sw_active` 切过去：

```sh
cd /tmp
# 从 PC 传两个文件（PC 起 HTTP）
wget http://192.168.1.7:8000/kernel.bin -O uImage
wget http://192.168.1.7:8000/root.bin   -O rootfs

# 写备用槽 k1/r1（先确认 mtd 号：cat /proc/mtd）
flash_erase /dev/mtd6 0 0
nandwrite -p /dev/mtd6 uImage
flash_erase /dev/mtd7 0 0
nandwrite -p /dev/mtd7 rootfs

# 切换活动系统到 k1 并重启
nv setenv sw_active 1
nv setenv sw_commit 1
reboot
```

> 方法二依赖原厂 `mtd`/`nandwrite` 工具的实际参数，不同固件版本可能有差异；**方法一经真机验证，优先用方法一**。

---

## 首次启动后

1. 等约 1-2 分钟，浏览器开 `http://192.168.1.1`（PC 网线接 LAN 口）。
2. root 无密码登录 → **第一件事执行 `passwd` 设密码**。
3. WiFi：默认由 `wifi-kzs` 开机自启 2.4G（`wifi-kzs` 脚本内的 MIB 决定 SSID/PSK）；5G 按原设计不启 AP。
4. 验证无 panic：`dmesg | grep -iE 'panic|BadVA|Oops'` 应为空。

## 已知限制

- kernel 与 rootfs 必须配套写入（k1/r1 同一槽），不要只更新其中一个。
- 这是 MIPS `mips_24kc` 平台镜像，仅适用友华 YHGW / RTL9607C 同硬件。
- 刷机有风险，务必先备份原厂 `mtd0`~`mtd11`（教程见项目 README）。
