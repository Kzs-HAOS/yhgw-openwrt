# 友华 YHGW PT925g中国电信定制版 (RTL9607C) OpenWrt 完整刷机包

镜像下载：https://github.com/Kzs-HAOS/yhgw-openwrt
新手上路，请多指教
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

## 方法二：从原厂系统 telnet 免 TTL 刷入（2026-12-12 真机验证通过）

前提：原厂系统能进 telnet root shell。隐藏页 `http://192.168.1.1/bd/modify_hide.asp` 勾选"启用 telnet"（重启失效），擦除重建 cfgfs 恢复出厂默认后，`admin` / `TeleCom_1234` 即为 uid=0 完整 root shell。若被错密锁定，先 `rm -f /var/telnetd.lock.*`，**只用正确账号登录，不要试错密码**。

原厂系统里有 `/bin/nv`（读写 U-Boot env）、`/bin/flash_erase`、独立 `wget`，但**没有 dd、没有 nandwrite，且 `/bin/mtd` 只有 show/writeOn（没有 write）**。正确做法是用 `flash_erase` + `cat 镜像 > /dev/mtdblockN` 写备用槽，再用 `nv` 切槽（详见 `docs/no_ttl_flash_research.md` 第七节）。

原厂跑在 k1/r1（`sw_active=1 sw_commit=1`）时，**OpenWrt 写进备用槽 k0/r0（mtd4/mtd5）**：

```sh
cd /tmp
# PC 起 HTTP 服务：python -m http.server 8000（目录指向本文件夹）
wget http://<PC_IP>:8000/kernel.bin -O /tmp/ow-kernel.bin
wget http://<PC_IP>:8000/root.bin   -O /tmp/ow-root.bin

# 先确认 mtd 号：cat /proc/mtd （本机型 k0=mtd4, r0=mtd5；运行槽 mtd6/7 写保护）
flash_erase /dev/mtd4 0 0
cat /tmp/ow-kernel.bin > /dev/mtdblock4
flash_erase /dev/mtd5 0 0
cat /tmp/ow-root.bin   > /dev/mtdblock5

# 校验：cmp 报 "EOF on ow-kernel.bin" 即前 N 字节完全一致（md5sum 整块会因尾部 0xFF 误报）
cmp /tmp/ow-kernel.bin /dev/mtdblock4
cmp /tmp/ow-root.bin   /dev/mtdblock5

# 切换活动系统到 k0/r0 并重启
nv setenv sw_active 0
nv setenv sw_commit 0
reboot
```

> 回滚：`nv setenv sw_active 1; nv setenv sw_commit 1; reboot` 切回原厂 k1/r1。
> **刷前务必先备份原厂 mtd0~mtd11**（mtd0 可按需跳过），并确认本机的槽位映射，不要照抄 mtd 号。两条路径均已真机验证：有串口用方法一，无串口用方法二。

---

## 首次启动后

1. 等约 1-2 分钟，浏览器开 `http://192.168.1.1`（PC 网线接 LAN 口）。
2. root 无密码登录 → **第一件事执行 `passwd` 设密码**。
3. WiFi：默认由 `wifi-kzs` 开机自启 2.4G（`wifi-kzs` 脚本内的 MIB 决定 SSID/PSK）；5G 按原设计不启 AP。
4. 验证无 panic：`dmesg | grep -iE 'panic|BadVA|Oops'` 应为空。

## 第三步：启用配置持久化（必做，否则配置重启丢失）

> 只写 kernel+rootfs 后，overlay 会落在内存 tmpfs，root 密码/hostname/网络/WiFi 等配置**重启即丢**。必须再写一次 `overlay_ext4_clean.img`（9MB ext4，MD5 `89a05b6fc198ce735470a350b44dcc8e`）。

串口登录 OpenWrt（root 空密码）或 SSH 进去后：

```sh
cd /tmp
wget http://<PC_IP>:8000/overlay_ext4_clean.img -O /tmp/overlay.img
md5sum /tmp/overlay.img          # 应为 89a05b6fc198ce735470a350b44dcc8e
# 可选：备份现有 rootfs_data（原厂 r1 后 9MB）
dd if=/dev/mtdblock8 of=/tmp/mtd8.bak bs=64k

mtd erase rootfs_data
mtd -f write /tmp/overlay.img rootfs_data
mtd verify /tmp/overlay.img rootfs_data   # 两次 MD5 一致即成功
reboot
```

重启后验证（决定性证据）：

```sh
mount | grep overlay     # 应见 /dev/mtdblock8 on /overlay type ext4 (rw)
dmesg | grep -i 'switching to'   # 应见 mount_root: switching to ext4 overlay
```

此后 `passwd` 设置的密码、`uci` 配置等都会写入 Flash，重启保留。制作该镜像的方法见项目 README "配置持久化（overlay）已解决"一节。

## 已知限制

- kernel 与 rootfs 必须配套写入（k1/r1 同一槽），不要只更新其中一个。
- 这是 MIPS `mips_24kc` 平台镜像，仅适用友华 YHGW / RTL9607C 同硬件。
- 刷机有风险，务必先备份原厂 `mtd0`~`mtd11`（教程见项目 README）。
