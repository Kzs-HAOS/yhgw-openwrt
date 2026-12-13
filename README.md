# 友华 YHGW（RTL9607C）OpenWrt 移植工程

> **全网首发 · 2026-12-08**  
> Linux 6.18.55 · LuCI · apk · firewall4 / nftables · Realtek 原厂无线驱动

本工程把 OpenWrt 移植到国内常见的**友华 YHGW 天翼网关**（Realtek RTL9607C，原厂 Luna SDK V3.1.0）上。目标不是做一份“能亮机”的内核镜像，而是把启动、网络、无线、包管理和 Web 管理界面完整串起来，形成一套可复现的构建与调试流程。

这是目前公开资料中第一份针对该机型的完整 OpenWrt 适配记录。

---

## 📦 完整可刷镜像（想直接刷机看这里）

`build/out/full-flash/` 提供**完整可刷**的镜像——基于真机验证过的 kernel + rootfs，已内置 FT panic 修复驱动、2.4G WiFi 自启、**dnsmasq（DHCP/DNS，2026-12-13 新增）**、干净配置（root 无密码、LAN 192.168.1.1、合法 board.json、LuCI 正常）：

| 文件 | 写入分区 | 物理地址 | MD5 |
|---|---|---|---|
| `kernel.bin` | k0 | `0x400000` | `0c8421664bc863d5fc5480e9c8220f48` |
| `root.bin` | r0 | `0x800000` | `827c10d1e9708b08d9066ab965193925` |
| `overlay_ext4_clean.img` | rootfs_data (mtd8) | `0x2100000` | `89a05b6fc198ce735470a350b44dcc8e` |

> ⚠️ **务必刷 r0（k0/r0），不要刷 r1（k1/r1）！** 2026-12-13 真机确认：内核 DTS 里 **r1=mtd7 只有 6M**(`0x1b00000`–`0x2100000`)，而 `root.bin` 是 6.3M(`0x64e000`)，刷进 r1 会导致 `VFS: Unable to mount root fs on 31:7` panic 反复重启（U-Boot 环境变量声称 r1=15M，但与内核实际分区表不符，不可信）。r0=mtd5 才是完整 15M，能装下镜像。一键脚本已固定写 r0。

> **三个文件都要写**才能同时得到"能启动 + 可持久化配置"。`overlay_ext4_clean.img` 是 9MB 的 ext4 overlay（只含空 `upper/`、`work/`，系统文件全部来自 `/rom` squashfs），解决配置重启丢失问题，详见下方"overlay 持久化"。`root.bin` 内置 dnsmasq，手机连 WiFi `kzs` 可自动拿到 192.168.1.x 地址上网（旧包缺 DHCP 导致"信号满格但连不上"，已修复）。

完整刷机步骤见 **`build/out/full-flash/FLASH_GUIDE.md`**，提供三条路径：
1. **一键脚本**（`tools/one_click_flash.py`，免 TTL，自动设网段+探测槽位+写三分区+切槽+重启，含回滚开关）——最省事；
2. U-Boot + TFTP 直刷（有串口）；
3. 手动 telnet 免 TTL（理解原理/排障用）。

目录内另附 `rtl8192cd_ftfix.ko`（MD5 `904fbc3dbbf1fe22ccdefb20fedde893`，仅供需要单独替换驱动时备用；正式 root.bin 已含修复，无需手动加载）。

> **免 TTL 已实证成功（2026-12-12）：** 刷回纯原厂后，靠 telnet（`admin` / `TeleCom_1234`）拿 root shell，`wget` 传镜像，`flash_erase` + `cat 镜像 > /dev/mtdblockN` 写入备用槽 k0/r0，`nv` 切槽重启即进 OpenWrt，全程未接串口。证据与踩坑见 `docs/no_ttl_flash_research.md` 第七节。原厂系统**没有 dd、没有 nandwrite，mtd 也没有 write 子命令**，旧教程里的写法都是错的。

> ⚠️ **旧文件 `build/out/yhgw-openwrt-clean.img` 只是 `rootfs_data` overlay 分区，不能单独刷入，刷了设备起不来。** 它仅用于"已有基础系统后替换 overlay"，普通用户请忽略，改用上面的完整包。

> ⚠️ `build/out/openwrt-...-squashfs-sysupgrade.bin` 是早期实验性构建，rootfs 精简且不含 FT fix，同样不建议直接刷。

---

## 当前状态

| 功能                    | 状态                               | 说明                                                                                                                                                                                      |
| --------------------- | -------------------------------- | --------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| Linux 6.18.55 启动      | 已验证                              | `logs/openwrt_ramboot2.txt` 中可见 `MIPS OpenWrt Linux-6.18.55` 与 `machine is Youhua YHGW (RTL9607C)`                                                                                      |
| 4 个 LAN 口             | 已适配                              | 设备树中 `mag0..mag3` 对应 LAN1..LAN4；上游 rtl960x 补丁提供 switch/DSA 支持                                                                                                                           |
| Wi-Fi（2.4G / 5G）      | 2.4G 已启用可用；FT panic 与 DHCP 均已修复并永久固化 | FT fix 驱动已写入 Flash 开机自动加载（MD5 904fbc3d…）；`wifi-kzs` 已补上 `ip link set wlan0 up`，跨射频切信道不再 panic。2.4G 自扫实测 beacon 正常（SSID kzs，-52 dBm，WPA2-CCMP），开机自启已配，长时间静置 0 panic。**2026-12-13：修复"信号满格但连不上"——根因是精简固件无 DHCP 服务端，已在 root.bin 内置 dnsmasq 并开机自启，手机连上自动拿 192.168.1.x IP。** 5G（wlan0）实测可在 channel 36 起 AP、与 2.4G 并存且 0 panic，但原厂 5G 功率表无法可靠提取、beacon 辐射未获证实，故正式包仍按原设计只启 2.4G。详见下方专节与 docs/no_ttl_flash_research.md 第八节 |
| LuCI Web 管理           | 已验证                              | 设备上已运行 LuCI，见 `dumps/luci-index.json`、`luci_login.html`                                                                                                                                 |
| apk 包管理               | 曾不可用，已修复                         | 原因为 `world` 中存在损坏的版本钉住，且源列表含不存在的 target feed；修复后可用，但需 `--allow-untrusted`                                                                                                               |
| firewall4 / nftables  | 已验证                              | `dumps/ap_nft.json` 为设备上实际 nftables 规则                                                                                                                                                  |
| 配置持久化（overlay）        | 已解决（2026-12-13，真机验证）           | 根因是 mtd8(rootfs_data) 未格式化，OpenWrt 报 `no usable overlay filesystem, using tmpfs overlay`；写入 ext4 overlay 后 `switching to ext4 overlay`，重启后 hostname/标记文件均保留。详见下方专节                              |
| 持久化运行                 | 设备已使用                            | 已有设备直接以 OpenWrt 作为日常系统；分区布局仍建议自行确认并做好备份                                                                                                                                                 |
| 免 TTL 刷入                | 真机实证成功（2026-12-12）             | 纯原厂系统下 telnet + wget + flash_erase + cat + nv 完成，全程未接串口；详见 docs/no_ttl_flash_research.md 第七节                                                                                                   |
| PON 注册 / VoIP / TR069 | 未移植                              | 原厂 Luna 专有组件不在本工程范围内                                                                                                                                                                    |

本工程早期验证使用 **initramfs 内存启动**，不触碰原厂 Flash；首发设备上已直接以 OpenWrt 作为日常系统运行。两种方式均在真实硬件上验证过。

---

## 首发版本已知问题

### 1. Wi-Fi 基本不可用，连接可能触发内核 panic

> **2026-12-09 深夜结论：2.4G 已启用并实测可用，panic 问题已解决。** ioctl 补丁与 FT fix 驱动均已永久固化进 Flash；2.4G 经 `/etc/init.d/wifi-kzs` 启用，自扫扫到本机 beacon（SSID `kzs`、-52 dBm、WPA2-CCMP），开机自启已配，全程 0 panic。以下为历史问题分析，保留备查。详见 `logs/diag_20261209/wifi_enable_result.md` 与 `ftfix_persist_result.md`。

串口实测（`logs/diag_20261208/`）：

- `kmod-rtl8192cd` 已加载，`wlan1` 上 2.4G `hostapd` 进程存在，`iw dev` 显示 AP 在 channel 6；
- `wlan0` 处于 DOWN 且为 `managed`，5G AP 未启动，`/var/run/hostapd-kzs-5g.conf` 未生成；
- `mibset` 写入原厂射频表失败，日志反复出现：
  - `wlan1: 私有表不可用，使用固定 cmd 0x89f1`
  - `set_mib: Operation not permitted`
- 缺少 `TXPWR_LMT` 等 MIB 时 2.4G 发射功率为 0，手机基本扫不到 SSID；客户端关联时驱动可能命中未注册 RF 操作而 panic。

根因已经定位到 Linux 6.18 的 netdev ioctl 分发变化：`SIOCDEVPRIVATE..SIOCDEVPRIVATE+15`（`mibset` 使用的 `0x89f1`）现在走 `ndo_siocdevprivate`，而厂商驱动只实现了老的 `ndo_do_ioctl`，所以 `set_mib` 根本到不了 `rtl8192cd_ioctl()`。这不是 UCI 配置问题。

已在源码侧修复：`vendor/src/8192cd_osdep.c` 中增加了 `rtl8192cd_siocdevprivate()` 转接函数，并挂到全部 `net_device_ops` 上；WSL 构建树可用 `tools/wsl_patch_siocdevprivate.sh` 一键打同样的补丁。

**2026-12-09 更新：补丁已编译并部署到设备。** 采用 stripped 版 `rtl8192cd_new_stripped.ko`（3.7 MB，MD5 `e15ef929…`）替换了设备上的 `/lib/modules/6.18.55/rtl8192cd.ko`。二进制级验证确认补丁生效：`net_device_ops` 的 `.ndo_siocdevprivate` 槽位（文件偏移 `0x159ed0`）保存函数地址 `0x1d118`，设备上该偏移实测为 `00 01 d1 18`，与本地新模块一致。详见 `logs/diag_20261209/wifi_ioctl_fix_report.md`。

设备实测（不启 hostapd、无客户端关联）确认 **EPERM 已消失**：`mibset wlan1 ssid=kzs` 现在返回成功，只剩驱动"私有表不可用，使用固定 cmd 0x89f1"的兜底提示，说明 `0x89f1` 已能到达驱动。不过部署后暴露出**第二个独立的 panic**，导致 WiFi 仍无法正常使用（见下）；带客户端场景下的射频效果因此未能复测。

### 2. 802.11r（FT）信道切换触发内核 panic（新发现，开机必现）

部署 ioctl 补丁后抓到另一处 panic，调用栈：

```
cfg80211_ft_event → realtek_update_ft_ies → SwChnl →
config_phydm_switch_band_8822b → config_phydm_read_rf_reg_8822b →
phy_query_bb_reg+0x0/0xd4 [rtl8192cd]   BadVA 0xd5c
```

触发者为 `iw` 进程处理 802.11r 快速漫游事件时的信道切换，驱动在 `phy_query_bb_reg` 用未初始化的 adapter 指针访问 RF 寄存器。这与 ioctl 补丁无关，是厂商驱动在 6.18 上的另一处移植缺陷，正对应用户反馈的"连上就 panic"。该 panic 在开机约 37 秒、hostapd 启动时必现，一度使设备陷入重启循环。

**历史处置（已废止）：** 一度禁用 `wifi-kzs`/`wpad`/`hostapd` 自启让设备维稳。真正的根因见下方 2026-12-12 更新——并不是驱动空指针，而是 `wifi-kzs` 启动脚本把 `ip link set wlan0 up` 注释掉了，wlan0 未初始化导致 2.4G 处理漫游时跨射频切信道 panic。现在 WiFi 已恢复自启并长期稳定运行。

**2026-12-09 晚更新 — FT panic 修复已编译并在真机验证通过：**

根因是 `dm->priv == NULL`（`phy_query_bb_reg` 的 `a0=0`，BadVA 0xd5c）。已在源码侧修复：

- `tools/wsl_patch_ft_panic.sh`：在 `UpdateBBRFVal88XX_AC()` 调 phydm 前自愈 `dm->priv`，并在  
  |  |  |  |  
  | --- | --- | --- |  
  `phydm_interface.c` 的 `odm_get_bb_reg/set_bb_reg` 增加 `if (!dm || !dm->priv)` 空指针防护；
- 编译出 `rtl8192cd_ftfix.ko`（3,760,596 B，MD5 `904fbc3dbbf1fe22ccdefb20fedde893`）。

实机验证（TFTP 内存启动，全程未写 Flash，详见 `logs/diag_20261209/ftfix_validation_result.md`）：

1. 发现 bootm 新镜像后 `/lib/modules` 会被坏 overlay（`/dev/mtdblock8`）里的旧驱动覆盖，故改为把驱动 wget 到可写的 `/tmp`；
2. `rmmod rtl8192cd`（旧版）→ `insmod /tmp/rtl8192cd_ftfix.ko`，均成功（RC=0），**未触发**此前必现的 cfg80211 panic；
3. `ifconfig wlan1 up` 正常，`mibset wlan1 ssid=FTTEST` 返回 0x89f1 / RC=0（ioctl 补丁生效）；
4. `dmesg` 中 panic/BadVA/Oops/phy_query_bb 计数 **0**，系统稳定运行 11 分钟以上。

注意：FT fix 驱动仅验证了加载/卸载/ioctl 与长时间稳定；完整的 802.11r 客户端关联→漫游触发链需真实 802.11r 客户端补测。且修复驱动因 overlay 满 + ext4 损坏，尚未写入日常系统，断电后设备回到旧驱动。


**2026-12-09 深夜更新 — FT fix 已永久固化到日常系统：**

在内存验证有效后，采用「先备份再固化」：

1. 完整备份 mtd8 镜像（`6eef0144…`）与全部配置到 `dumps/backup_20261209/`（可回滚）；
2. WSL e2fsck 查明损坏集中在旧驱动 inode（195）与其目录（194），在副本上修复镜像，写入 FT fix 驱动，复检 e2fsck RC=0 干净；
3. U-Boot 离线写回：先按物理地址 `0x2100000` 逐字节验证地址正确，再 `spi_nand erase`+`write`，回读 `cmp.b` 完全一致；
4. 重启日常系统验证：`/lib/modules/6.18.55/rtl8192cd.ko` = FT fix（MD5 `904fbc3d…`）已加载，overlay 从 100% 满修到 62%，11 个配置全在，panic/BadVA/EXT4-error 全为 0。

详见 `logs/diag_20261209/ftfix_persist_result.md`。

**2026-12-12 最终结论（免拆刷入后的稳定性修复）：** 免 TTL 刷入后每约 89 秒必现一次 `iw` 触发的 FT panic。先后打 V2/V3/V4 驱动补丁均属"打地鼠"，未根治；最终定位为 `wifi-kzs` 里 `# ip link set wlan0 up` 被注释——脚本注释早已写明 wlan0 必须完成一次初始化，否则跨射频切信道会命中未注册 RF 操作。取消该行注释、重打包 root.bin 后，静置 230 秒 0 panic，hostapd/wlan0/wlan1 全部正常，LuCI HTTP 200。**这是当前正式镜像里的修复，不需要用户手动改驱动或关 802.11r。** 详见 `docs/no_ttl_flash_research.md` 第八节。

另注（已解决）：设备 overlay 曾有 EXT4 错误（`inode #194`/`inode #195`），已通过离线 e2fsck 修复并把 FT fix 驱动固化，见上方 2026-12-09 深夜更新。

### 3. apk 曾完全不可用

串口实测原因有两处：

1. `/etc/apk/world` 中残留两条损坏的依赖钉住：
   - `luci-i18n-base-zh-cn><Q1/W90+GhKMch4WgsIMeYNjvcskYo=`
   - `luci-theme-argon><Q1kBevEgFASs0DkWx2qM1vhWVeVOM=`
2. `/etc/apk/repositories.d/distfeeds.list` 中有一条官方并不存在的源：
   - `https://downloads.openwrt.org/snapshots/targets/realtek/rtl960x/packages/packages.adb`

修复方式（已在本机执行，原文件已备份为 `.bak.20261208`）：

```bash
cp /etc/apk/world /etc/apk/world.bak.20261208
cp /etc/apk/repositories.d/distfeeds.list /etc/apk/repositories.d/distfeeds.list.bak
sed -i '/snapshots\/targets\/realtek\/rtl960x\/packages\/packages.adb/d' /etc/apk/repositories.d/distfeeds.list
sed -i 's/^luci-i18n-base-zh-cn>.*/luci-i18n-base-zh-cn/' /etc/apk/world
sed -i 's/^luci-theme-argon>.*/luci-theme-argon/' /etc/apk/world
sed -i '/^luci-theme-argon$/d; /^dropbear$/d' /etc/apk/world
cat >> /etc/apk/repositories.d/customfeeds.list <<'EOF'
https://downloads.openwrt.org/snapshots/packages/mips_24kc/luci/packages.adb
https://downloads.openwrt.org/snapshots/packages/mips_24kc/routing/packages.adb
https://downloads.openwrt.org/snapshots/packages/mips_24kc/telephony/packages.adb
EOF
apk update --allow-untrusted
```

验证结果：`OK: 9616 distinct packages available`，`apk add --no-cache --allow-untrusted --simulate htop` 可正常解析依赖。由于镜像内只有构建时的 `public-key.pem`，访问官方源仍需 `--allow-untrusted`，这是当前已知限制，不影响实际安装。

---

## 配置持久化（overlay）已解决 — 2026-12-13

**症状：** 免 TTL 刷入后系统能跑，但所有配置（root 密码、hostname、网络、WiFi 设置）重启即丢失。

**根因（串口 dmesg 实证）：**

```
[12.656] mount_root: no usable overlay filesystem found, using tmpfs overlay
[28.963] jffs2: cannot read OOB for EB at 00000000, requested 8 bytes, read 8 bytes, error -77
```

`rootfs_data`（mtd8，物理 `0x2100000–0x2a00000`，9MB）从未格式化——免 TTL 刷入只写了 k0/r0，mtd8 里还是原厂残留数据（头 `d4 dc d0 bc…`），jffs2 读 OOB 报 `-77` 挂载失败，于是 overlay 退到内存 tmpfs。注意 **FT fix 驱动与 wlan0 修复都在 `/rom` squashfs 里，不依赖 overlay**，所以之前即使配置不持久，WiFi/panic 修复也一直在。

**修复：** 在 mtd8 上建立一个标准 ext4 overlay（卷标 `rootfs_data`，仅含空 `upper/`、`work/`，系统文件全部从 `/rom` 读），复刻了早期设备 `mount_root: switching to ext4 overlay` 的成功路径。

```sh
# PC 侧用 mkfs.ext4 制作 9MB 镜像（见 build/out/overlay_ext4_clean.img）
# 设备侧写入 mtd8：
mtd erase rootfs_data
mtd -f write /tmp/overlay.img rootfs_data
mtd verify /tmp/overlay.img rootfs_data   # MD5 一致
reboot
```

**验证（真机，重启两次）：**

```
EXT4-fs (mtdblock8): mounted filesystem ... r/w
mount_root: switching to ext4 overlay
/dev/mtdblock8 on /overlay type ext4 (rw,noatime)
overlayfs:/overlay on / type overlay (upperdir=/overlay/upper, workdir=/overlay/work)
```

写入 `/etc/overlay-persist.mark` 和 `uci set system.@system[0].hostname=YHGW-OWRT` 后重启，标记文件仍在、提示符变为 `root@YHGW-OWRT:~#`，**持久化确认生效**。官方包已把 `overlay_ext4_clean.img` 列为必写文件，刷机步骤见 `FLASH_GUIDE.md`。

> 备注：`rootfs_data` 这段物理空间本就复用自原厂 r1 镜像的后 9MB（早期方案即如此），回滚靠 k1 内核 + r1 前 6MB rootfs；回滚材料 `dumps/flash_backup/mtd7.bin`（原厂 r1 全片）已保留。

---

## 2.4G WiFi「信号满格但连不上」已解决 — 2026-12-13

**现象：** 手机能扫到 `kzs`、信号满格，但连上后拿不到 IP、无法上网。

**根因：** 精简固件的 rootfs 里**根本没有 DHCP/DNS 服务端**——无 `dnsmasq`/`odhcpd`/`udhcpd` 二进制、无 `/etc/config/dhcp`、无 53/67 端口监听。WiFi 关联（hostapd）正常，但客户端拿不到 IP，所以表现为"连不上"。这不是射频/功率问题。

**修复：** 在构建树 `~/openwrt` 里启用并编译了与固件库完全匹配的 `dnsmasq 2.93`（`tools/rebuild_root_dhcp.sh` 把二进制 + init + `/etc/config/dhcp` + 开机链接固化进 `root.bin`）。因固件无 `dnsmasq` 系统用户，init 脚本已改为以 root 运行（chown/user/group 三处补丁）。

DHCP 池 `192.168.1.100–240/24`，租期 12h，DNS 53 端口同开。

**真机验证（当前设备 k0/r0）：**
- `dnsmasq` 编译产物依赖 `libubus.so.20260925` / `libubox.so.20260721` —— 与设备固件自带库版本一致，`--version` 正常；
- 修正 init 的 user/group 为 root 后，`/etc/init.d/dnsmasq restart` 成功：67 端口监听、`DHCP, IP range 192.168.1.100 -- 192.168.1.249`；
- **重启后 dnsmasq 自动运行**：注意经 procd/ubus 的 init 方式在本精简固件上 `start` 返回 0 但拉不起进程，故最终在 `/etc/rc.local` 用命令行 daemon 模式固化启动（已验证开机自启、UDP 67 监听），0 panic；
- 发布 `root.bin` 已重打包固化（MD5 `827c10d1…`，池调整为 `.100–.240`），刷入用户开箱即有 DHCP。

> 排障：`ps | grep dnsmasq` 应在；`netstat -lunp | grep :67` 应见监听；`logread | grep dnsmasq` 应见 `DHCP, IP range`。若手机仍拿不到 IP，先确认手机 DHCP 未设静态。

---

## 5G WiFi 尝试结论 — 2026-12-13

对 5G（wlan0，RTL8822B 的 Band 2 / 5GHz 射频）做了实机尝试，结论如实记录：

**可以起 AP，且不与 2.4G 冲突、0 panic。** 用一份独立的 nl80211 hostapd 配置（`hw_mode=a`、`channel=36`、SSID `kzs-5g`）在 wlan0 上启动后：

```
wlan0: type AP, channel 36 (5180 MHz), width 20 MHz, center1 5180 MHz
wlan1: type AP, channel 6 (2437 MHz)     # 2.4G 不受影响
hostapd -B rc=0，两个 hostapd 进程并存
dmesg | grep -icE 'panic|Oops|BadVA' = 0，uptime 持续增长
```

驱动编译配置里 `CONFIG_BAND_5G_ON_WLAN0` 一路会把 `phyBandSelect` 按 `hw_mode=a` 自动设为 `PHY_BAND_5G`（`vendor/src/8192cd_cfg80211.c`），所以**无需手动 mibset 切频段**。这推翻了早前"5G 必然触发跨射频 panic"的判断——那个 panic 的真正根因其实是 wlan0 未初始化（已修复）。

**但默认不启用 5G，原因有二：**

1. **beacon 辐射未获证实。** 2.4G 之所以可用，靠 `wifi-kzs` 用 `mibset` 写入整套原厂 `TXPWR_LMT`/功率表（缺表则发射功率为 0）。原厂 5G 功率表存在于 cfgfs（`mtd3`）的 `HW_WLAN0_TX_POWER_5G_HT40_1S_A/B` XML 字段里，但这些表在 yaffs2 镜像中分散存储，直接提取不可靠；`mibset` 对 `pwrlevel5GHT40_1S_A` 虽返回 rc=0，但完整的 196 字节表精确值/字节序未核实，**写错有误烧功放的风险**，故没有盲目写入。设备端 `iw survey` 的 `transmit time` 在 2.4G（已证实可辐射）上也恒为 0，说明该统计对本驱动不可靠，不能用来判定 5G 是否有 beacon。本机无第二台 WiFi 设备可交叉扫测，PC 也没有物理 WiFi 网卡。
2. **反复重建 hostapd 会触发系统重启。** 在多次 `killall hostapd` + 重建 AP 的过程中出现过一次 `Reboot failed -- System halted` 并自动重启。为守住"最稳定"底线，不再反复折腾 5G。

**当前交付状态：** 官方 root.bin 仍按原设计**只启 2.4G**；5G AP 的启动配置仅作为实验保留在设备上（`/var/run/hostapd-kzs-5g.conf`，在 tmpfs 中、重启即失效，不会进正式包）。如需进一步推进 5G，正确方向是：从**原厂运行中的系统**（而非离线镜像）用 `iwpriv wlan0 get_mib` 导出完整 5G 功率表真值，再固化进启动脚本。那需要把设备切回原厂槽操作，属于独立于本次交付的工作。

---

## 硬件平台

| 项目   | 参数                                                                                |
| ---- | --------------------------------------------------------------------------------- |
| 主控   | Realtek RTL9607C / RTL9603C，MIPS interAptiv，4 线程，约 900 MHz                        |
| 内存   | 512 MB DDR3（Linux 6.18.55 启动日志识别）                                                 |
| 存储   | 128 MB SPI-NAND，2048 B page，64 B OOB                                              |
| 无线   | 2 × RTL8822BE（PCIe0 / PCIe1）；厂商驱动同时支持 RTL8192EE                                   |
| 网络   | 内置交换机，4 个 LAN 口                                                                   |
| 串口   | TTL 115200 8N1，U-Boot 提示符 `9607C/9603C#`                                          |
| 原厂分区 | `boot / env / env2 / config / k0 / r0 / k1 / r1 / framework1 / framework2 / apps` |

原厂为 A/B 双系统布局（`k0+r0` 与 `k1+r1`），因此内存启动失败后断电重启即可回到原厂固件。

---

## 目录说明

| 路径                   | 内容                                                     |
| -------------------- | ------------------------------------------------------ |
| `build/bsp/`         | 本机型设备树 `rtl9607c-yhgw.dts` 与镜像定义片段                     |
| `build/pr20064.diff` | OpenWrt PR #20064 的 rtl960x 子目标补丁（BT-PON BT-G711AX 基线） |
| `build/out/`         | 构建产出的 initramfs-kernel 与 squashfs-sysupgrade 镜像        |
| `build/out/full-flash/` | **正式完整刷机包**（kernel.bin + root.bin + FLASH_GUIDE.md） |
| `docs/`              | 原厂 telnet/版本研究、刷回原厂实战、免 TTL 刷入实证                       |
| `vendor/`            | RTL8192CD 厂商驱动核心源码与构建文件（来自 GPL-for-GP3000，已适配 6.18）    |
| `tools/`             | 串口、TFTP、ubus/CGI、驱动补丁、镜像构建等脚本                          |
| `dumps/`             | 原厂 Flash 备份、分区镜像、设备侧接口数据（含本机隐私，发布前需剔除）             |
| `logs/`              | 串口抓包、U-Boot 交互日志，以及 `diag_20261208/` 下的首发问题诊断记录        |
| `stock_boot.log`     | 原厂固件完整启动日志，用于还原分区表与硬件信息                                |

---

## 构建方法

构建环境为 WSL/Ubuntu，OpenWrt 源码置于 `~/openwrt`，内核版本 6.18.55。

### 1. 准备 rtl960x 子目标

`build/pr20064.diff` 为上游 rtl960x 支持补丁。由于 `config-6.18` 需要单独处理，实际应用中按 `tools/apply_dsa_patch.sh` 的方式分段 `git apply`。

关键改动包括：

- 新增 `target/linux/realtek/rtl960x` 子目标；
- 新增 RTL9607C 平台补丁与内核配置；
- 修正 `02_network`，在无 DSA 时使用 `eth0`；
- 添加 `bt-pon,bt-g711ax` 的 uboot-envtools 配置。

### 2. 加入本机型

```bash
bash tools/wsl_setup_board.sh
```

该脚本会完成：

- 将 `build/bsp/rtl9607c-yhgw.dts` 安装为 `rtl9607_youhua_yhgw.dts`；
- 追加 `Device/youhua_yhgw` 镜像定义；
- 写入 `.config`：`CONFIG_TARGET_realtek_rtl960x`、initramfs、squashfs、firewall4 等。

保留原厂 cmdline 的 mtdparts：

```bash
bash tools/fix_cmdline.sh
# CONFIG_MIPS_CMDLINE_FROM_BOOTLOADER=y
```

### 3. 集成 Realtek 无线驱动

厂商驱动树来自 `jameywine/GPL-for-GP3000`（Linux 5.10 分支），本工程将其移植到 6.18.55：

- `tools/wsl_dl_8192cd.sh`：拉取 GPL 源码；
- `tools/wsl_copy_core.sh`：拷贝核心源码到 `vendor/src/`；
- `tools/wsl_patch_src.sh`：开启 RTL8192EE / RTL8822B，关闭暂时不稳定的 WPS / 11W；
- `tools/wsl_add_pkg_conf.sh`：生成 `kmod-rtl8192cd` 包配置；
- `tools/wsl_patch_siocdevprivate.sh`：为 6.18 补上 `ndo_siocdevprivate`，修复 `mibset` 的 `0x89f1` ioctl（见“已知问题”）；
- `vendor/src/compat_618.h`、`tools/compat_618.h`：6.18 内核 API 兼容层。

随后创建 `wifi-kzs` 启动包：

```bash
bash tools/wsl_make_wifikzs.sh
```

`wifi-kzs.init` 会等待 `wlan0/wlan1` 出现，使用 `mibset` 写入 Realtek 私有 MIB（包含 `opmode=16`、频段、PSK 等），再由 `hostapd` 启动双频 AP，并桥接到 `br-lan` 或 `switch.1`。

### 4. 构建镜像

```bash
bash tools/wsl_build_image.sh
bash tools/build_wifi.sh
```

输出位于 OpenWrt 的 `bin/targets/realtek/rtl960x/`，本仓库副本在 `build/out/`：

- `openwrt-realtek-rtl960x-youhua_yhgw-initramfs-kernel.bin`：内存启动验证用；
- `openwrt-realtek-rtl960x-youhua_yhgw-squashfs-sysupgrade.bin`：实验性刷机包，暂不建议直接写入 Flash。

---

## 运行与调试

### 临时启动（推荐）

主机侧启动精简 TFTP 服务：

```bash
python3 tools/tftp_min.py --root build/out --ip 10.0.0.231
```

串口进入 U-Boot 后执行：

```
setenv ipaddr 10.0.0.222
setenv serverip 10.0.0.231
tftpboot 0x82000000 openwrt-realtek-rtl960x-youhua_yhgw-initramfs-kernel.bin
bootm 0x82000000
```

注意：加载地址必须是 `0x82000000`。`0x80100000` 会在解压时覆盖内核，出现 `LZMA: uncompress or overwrite error 1`，见 `logs/openwrt_ramboot.txt`。


### 常用工具

| 脚本                         | 用途                                     |
| -------------------------- | -------------------------------------- |
| `tools/serial_login.py`    | 串口登录尝试，按 `Login:` / `Password:` 提示对齐发送 |
| `tools/enter_uboot*.py`    | 重启并打断 U-Boot 自动启动                      |
| `tools/serial_cmd_file.py` | 通过串口批量执行命令，日志落盘到 `logs/`               |
| `tools/tftp_min.py`        | Windows 下可用的精简 TFTP 服务端，支持 RRQ/WRQ     |
| `tools/dump_partitions.py` | 导出 mtd 分区                              |
| `tools/ubus_call.py`       | 通过 LuCI/ubus JSON-RPC 调用系统方法           |
| `tools/ubus_exec.py`       | 通过 `file exec` 远程执行命令                  |
| `tools/ubus_file.py`       | 通过 ubus 读写设备文件                         |
| `tools/cgi_download.py`    | 通过 `cgi-bin/cgi-download` 下载设备文件       |

示例：

```bash
python3 tools/ubus_call.py <设备地址> <口令> system board
python3 tools/ubus_exec.py <设备地址> <口令> "ip -o link"
python3 tools/ubus_file.py read <设备地址> <口令> /etc/config/network
```

本 README 不提供任何设备口令或真实网络拓扑；请填入自己设备的参数。

---

## 已知限制与风险

1. **持久化布局需自行确认。** 原厂 `apps` 分区大但布局特殊，overlay 尝试过 JFFS2、F2FS、EXT4（`tools/build_overlay.sh`、`tools/build_f2fs.sh`、`tools/build_ext4_overlay.sh`）。首发设备已直接运行 OpenWrt，但其他机器复现时仍需按实际分区表操作并保留备份。
2. **原厂能力缺失。** PON 注册、OMCI、VoIP、TR069 依赖 Luna SDK 闭源组件，切换 OpenWrt 后光猫业务需要由运营商设备或原厂系统承担。
3. **分区表不能照抄。** 原厂 cmdline 中的 mtdparts 与 OpenWrt 镜像布局并不等价；错误写入会破坏双系统备份分区。
4. **不要公开隐私数据。** `dumps/`、`logs/`、`build/rootfs_r1/` 含 MAC、校准数据、可能的 LOID/配置等本机信息；公开发布前请剔除。
5. **清理凭据。** `tools/ubus_login.json` 内含实验用口令，公开发布前必须改为占位符。
6. **合规使用。** 本项目仅用于个人设备的学习与研究，请遵守当地法规及运营商协议，不要用于绕过认证或盗用业务。

---

## 致谢与许可

- OpenWrt 项目及 `rtl960x` 子目标补丁作者（PR #20064 / BT-PON BT-G711AX）；
- `jameywine/GPL-for-GP3000` 提供 RTL8192CD 厂商驱动源码；
- Realtek 提供的 GPL 驱动与固件二进制；
- 所有参与串口抓包、分区备份、驱动兼容层调试的折腾者。
- 同学姚子谦

OpenWrt 内核与驱动源码遵循 GPL；原厂固件、校准数据和运营商配置不得随本工程再分发。

**全网首发，欢迎复现、挑错与改进。**
