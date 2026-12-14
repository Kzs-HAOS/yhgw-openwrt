# 友华 YHGW PT925g中国电信定制版 (RTL9607C) OpenWrt 完整刷机包

镜像下载：https://github.com/Kzs-HAOS/yhgw-openwrt
新手上路，请多指教

> **2026-12-14 更新（重要）：** ①`root.bin` 已内置 dnsmasq，并在 `/etc/init.d/dnsmasq`（开机 S50 自启链）直接拉起 DHCP，手机连 `kzs` 可自动拿 192.168.1.x IP。② 2.4G WiFi 稳定性修复：已关闭 netifd 对无线的接管（清空无线配置、移除 ieee80211 hotplug、禁用 wpad 自启），WiFi 由固件自带的 `wifi-kzs` 独立托管，不会再在开机约 100 秒时被重配而掉线。③ 内置完整 USB2.0 Host + USB mass storage，插 U 盘约 3 秒自动挂载到 `/mnt/usb/<分区名>`，支持 FAT32 / exFAT / NTFS 读写（已实测 exFAT/FAT32 读写正常）。④ 双频 WiFi 同时启用：2.4G `kzs`（信道 6）+ 5G `kzs-5g`（信道 36 / 802.11ac），密码均 `Km070919`。⑤ **必须刷 r0（k0/r0），不能刷 r1！** 真机确认内核分区表里 r1(mtd7) 只有 6M，装不下 `root.bin`，刷 r1 会 `VFS: Unable to mount root fs on 31:7` panic 反复重启；r0(mtd5) 是完整 15M。本指南与一键脚本均已固定为 r0 方案。最新 MD5：`kernel.bin`=`c2eebafc9dd9431b9cfbf55ba9739a85`，`root.bin`=`3ebba4b121e0fe04bf1bd0cff70c2be3`。
---

## 零、一键脚本刷入（免 TTL，最省事 — 2026-12-13 新增）

`tools/one_click_flash.py` 把「设网段 → telnet → 传镜像 → 写三分区 → 切槽 → 重启」全自动完成，并内置 DHCP（无需再做下方第三步）：

**前置条件**（脚本无法代劳，需人工先做）：
1. 设备恢复纯原厂，LAN 口网线接 PC。
2. 开启原厂 telnet：浏览器开 `http://10.0.0.29/bd/modify_hide.asp` 勾选"启用 telnet"（此开关重启失效）。
3. telnet 账号固定 `admin` / `TeleCom_1234`，**一次登录成功**（连续错密码会锁 IP，需串口 `rm -f /var/telnetd.lock.*` 解锁）。

```sh
# 在 PC 上（需 Python 3），发布包与本脚本放在项目目录
python tools/one_click_flash.py --show-config   # 先打印当前网段配置确认
python tools/one_click_flash.py                 # 全自动：自动设 PC 网卡 10.0.0.231/24、探测设备、刷入
python tools/one_click_flash.py --ip 10.0.0.29 --nic "以太网"   # 指定设备 IP / 网卡名
python tools/one_click_flash.py --rollback      # 一键切回原厂槽
```

**网段可自行调整**（默认原厂 `10.0.0.x` 段）。优先级：命令行参数 > `tools/flash_config.json` > 脚本默认值：

```sh
# 方式一：命令行指定（下载源 IP 自动跟随 pc_ip）
python tools/one_click_flash.py --pc-ip 192.168.1.231 --ip 192.168.1.1
python tools/one_click_flash.py --no-setip --pc-ip 192.168.1.5 --ip 192.168.1.1  # PC IP 已手动设好

# 方式二：在 tools/flash_config.json 集中配置（可选，存在即生效）
# {"pc_ip":"192.168.1.231","netmask":"255.255.255.0","device_ip":"192.168.1.1",
#  "server_ip":"","device_ips":["192.168.1.1","192.168.1.29"]}
```

`pc_ip`=PC 要设的地址；`device_ip`=设备 telnet 地址（留空自动探测）；`server_ip`=设备下载镜像时访问的 PC 地址（留空自动等于 `pc_ip`）；`device_ips`=探测候选。设备与 PC 须同网段且地址不冲突。注意：出厂默认固件 br0=`192.168.1.1`，真机是靠串口加 `10.0.0.x` 别名才打通的，本脚本不含给设备加别名步骤，仅适用于设备已有一个与 PC 同网段地址的场景。

脚本**固定把 kernel/root 写进 r0（k0/r0 = mtd4/mtd5）并从 r0 启动**（因为 r1 分区只有 6M 装不下镜像，见顶部说明），原厂 k1/r1 槽完整保留作回滚。刷完 PC 网卡改回 `192.168.1.x/24`，开 `http://192.168.1.1`，手机连 `kzs` 即可上网。

> 下方方法一是有串口时的 U-Boot 直刷，方法二是手动 telnet（理解原理/脚本失败时排障用）。三条路径都能刷入同一套镜像。

---

## 方法一：U-Boot + TFTP 刷入（推荐，最可靠）

需要 TTL 串口进 U-Boot。PC 起 TFTP 服务，把本目录两个文件重命名后放到 TFTP 根目录：

```sh
cp kernel.bin uImage      # upk 命令找文件名 uImage
cp root.bin   rootfs      # upr 命令找文件名 rootfs
python3 tools/tftp_min.py --root <本目录> --ip 192.168.1.7
```

U-Boot 里（按顺序）——用 `upk`/`upr`（无数字后缀）写 **k0/r0**：

```
setenv ipaddr 192.168.1.3
setenv serverip 192.168.1.7
run upk               # TFTP 传 uImage → 校验 CRC → 擦写 k0 (0x400000)
run upr               # TFTP 传 rootfs → 校验 CRC → 擦写 r0 (0x800000)
setenv sw_active 0
setenv sw_commit 0
saveenv
reset
```

> ⚠️ 不要用 `run upk1`/`run upr1`——那是写 k1/r1，而内核里 r1 只有 6M，`root.bin` 6.3M 会挂载失败变砖。

刷完从 k0/r0 启动 OpenWrt。若起不来，改回 `setenv sw_active 1; saveenv; reset` 回到原厂 k1/r1。

---

## 方法二：从原厂系统 telnet 免 TTL 刷入（2026-12-12 真机验证通过）

前提：原厂系统能进 telnet root shell。隐藏页 `http://192.168.1.1/bd/modify_hide.asp` 勾选"启用 telnet"（重启失效），擦除重建 cfgfs 恢复出厂默认后，`admin` / `TeleCom_1234` 即为 uid=0 完整 root shell。若被错密锁定，先 `rm -f /var/telnetd.lock.*`，**只用正确账号登录，不要试错密码**。

原厂系统里有 `/bin/nv`（读写 U-Boot env）、`/bin/flash_erase`、独立 `wget`，但**没有 dd、没有 nandwrite，且 `/bin/mtd` 只有 show/writeOn（没有 write）**。正确做法是用 `flash_erase` + `cat 镜像 > /dev/mtdblockN` 写备用槽，再用 `nv` 切槽（详见 `source/docs/no_ttl_flash_research.md` 第七节）。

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

1. 等约 1-2 分钟，浏览器开 `http://192.168.1.1`（PC 网卡需设 `192.168.1.x/24`）。
2. root 无密码登录 → **第一件事执行 `passwd` 设密码**。
3. WiFi：默认由 `wifi-kzs` 开机自启 2.4G（SSID `kzs`，PSK `Km070919`）；**`root.bin` 已内置 dnsmasq，手机连上自动拿 192.168.1.x IP 即可上网**；5G 按原设计不启 AP。
4. USB：插上 U 盘后约 3 秒会自动挂载到 `/mnt/usb/` 下（如 `/mnt/usb/sda1`），FAT32/exFAT/NTFS 均可读写。
5. 验证无 panic：`dmesg | grep -iE 'panic|BadVA|Oops'` 应为空。
6. 若手机连上 WiFi 仍拿不到 IP：`ps | grep dnsmasq` 看服务是否在、`netstat -lunp | grep :67` 看 DHCP 端口。正常情况下二者都应存在（开机自启）。

## 第三步：启用配置持久化（必做，否则配置重启丢失）

> 只写 kernel+rootfs 后，overlay 会落在内存 tmpfs，root 密码/hostname/网络/WiFi 等配置**重启即丢**。必须再写一次 `overlay_ext4_clean.img`（**88MB ext4，格式化后约 78MB 可用**，MD5 `7948da6dbc74b5449277c33ed655c17e`）。mtd8 `rootfs_data` 分区实际为 90MB（起始 `0x2100000`），此镜像充分利用该空间，装软件/存配置都有余量。

串口登录 OpenWrt（root 空密码）或 SSH 进去后：

```sh
cd /tmp
wget http://<PC_IP>:8000/overlay_ext4_clean.img -O /tmp/overlay.img
md5sum /tmp/overlay.img          # 应为 7948da6dbc74b5449277c33ed655c17e（92274688 字节）
# 可选：备份现有 rootfs_data（90MB，需 /tmp 或 U 盘有足够空间）
# dd if=/dev/mtdblock8 of=/tmp/mtd8.bak bs=64k

mtd erase rootfs_data
mtd -f write /tmp/overlay.img rootfs_data
mtd verify /tmp/overlay.img rootfs_data   # 两次 MD5 一致即成功
reboot
```

重启后验证（决定性证据）：

```sh
mount | grep overlay     # 应见 overlayfs:/overlay ... upperdir=/overlay/upper
df -h /overlay           # 应见 /dev/mtdblock8 约 78M、可用 76M+
dmesg | grep -i 'switching to'   # 应见 mount_root: switching to ext4 overlay
```

此后 `passwd` 设置的密码、`uci` 配置等都会写入 Flash，重启保留。制作该镜像的方法见项目 README "配置持久化（overlay）已解决"一节。

## 已知限制

- kernel 与 rootfs 必须配套写入同一个槽（本方案为 k0/r0），不要只更新其中一个；且只能写 r0，不能写 r1（见顶部说明）。
- 这是 MIPS `mips_24kc` 平台镜像，仅适用友华 YHGW / RTL9607C 同硬件。
- 刷机有风险，务必先备份原厂 `mtd0`~`mtd11`（教程见项目 README）。
