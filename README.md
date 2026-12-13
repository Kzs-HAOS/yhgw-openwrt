# 友华 YHGW（RTL9607C）OpenWrt

> **全网首发** · Linux 6.18.55 · LuCI · apk · firewall4 / nftables · 2.4G WiFi · dnsmasq

本项目把 OpenWrt 移植到国内常见的**友华 YHGW 天翼网关**（Realtek RTL9607C，原厂 Luna SDK）上。提供**完整可刷镜像**：刷入后即是一套正常工作的 OpenWrt 系统——能启动、4 个 LAN 口可用、2.4G WiFi 可连、手机自动获取 IP、LuCI 管理界面可开、配置重启不丢。

刷机只占用设备的 A/B 双系统中的**一个槽**，另一个槽的原厂固件完整保留，随时可以切回。

---

## 功能一览

| 功能 | 说明 |
| --- | --- |
| 系统 | Linux 6.18.55，squashfs 根文件系统 + ext4 overlay，配置持久化 |
| 有线网络 | 4 个 LAN 口（DSA 交换机），LAN 地址 `192.168.1.1` |
| 无线 | 2.4G AP：SSID `kzs`，默认密码 `12345678`（可自行修改，见下方），WPA2-CCMP，信道 6，开机自启 |
| DHCP / DNS | 内置 dnsmasq，地址池 `192.168.1.100–240/24`，租期 12h，开机自启 |
| 管理界面 | LuCI（Web），浏览器打开 `http://192.168.1.1` |
| 包管理 | apk（访问官方源需加 `--allow-untrusted`） |
| 防火墙 | firewall4 / nftables |
| 串口 | TTL 115200 8N1，U-Boot 提示符 `9607C/9603C#` |
| 未移植 | PON 注册 / OMCI / VoIP / TR069（依赖原厂 Luna 闭源组件） |

---

## 硬件支持

| 项目 | 参数 |
| --- | --- |
| 主控 | Realtek RTL9607C / RTL9603C，MIPS interAptiv，4 线程，约 900 MHz |
| 内存 | 512 MB DDR3 |
| 存储 | 128 MB SPI-NAND |
| 无线 | 2 × RTL8822BE（PCIe0 / PCIe1），厂商驱动 |
| 网络 | 内置交换机，4 个 LAN 口 |
| 原厂分区 | `boot / env / env2 / config / k0 / r0 / k1 / r1 / framework1 / framework2 / apps` |

原厂为 A/B 双系统（`k0+r0` 与 `k1+r1`），本项目固定刷入 **k0/r0**，保留 k1/r1 原厂系统作回滚。

---

## 下载镜像

正式镜像位于 `build/out/full-flash/`，**三个文件都要写入**：

| 文件 | 写入分区 | 物理地址 | MD5 |
| --- | --- | --- | --- |
| `kernel.bin` | k0 | `0x400000` | `0c8421664bc863d5fc5480e9c8220f48` |
| `root.bin` | r0 | `0x800000` | `827c10d1e9708b08d9066ab965193925` |
| `overlay_ext4_clean.img` | rootfs_data (mtd8) | `0x2100000` | `89a05b6fc198ce735470a350b44dcc8e` |

下载后先校验 MD5（Linux/macOS 用 `md5sum`，Windows 用 `certutil -hashfile <文件> MD5`）。

> ⚠️ **必须刷 r0（k0/r0），不要刷 r1（k1/r1）。** 本机型的 r1 分区在内核里只有 6 MB，装不下 6.3 MB 的 `root.bin`，刷进 r1 会无法挂载根文件系统、反复重启。一键脚本已固定写 r0。

> ⚠️ 目录下 `root.bin.pre-*`、`root_authfix.bin`、`rtl8192cd_*.ko` 等是构建过程的中间文件，普通用户忽略；`build/out/yhgw-openwrt-clean.img` 只是 overlay 分区，**不能单独刷**，刷了设备起不来。

---

## 刷入方法

### 方法一：一键脚本（推荐，免 TTL）

在 PC 上（需 Python 3），把发布包与脚本放在同一项目目录，运行：

```bash
python3 tools/one_click_flash.py
```

脚本会自动完成：设置 PC 网卡网段 → 传入镜像 → 写入 k0/r0 与 overlay → 切换启动槽到 r0 → 重启。全程无需拆机、无需串口，并保留回滚开关。

**网段可自行调整**（默认按原厂 `10.0.0.x` 段：PC `10.0.0.231`、设备 `10.0.0.29`）。先打印当前配置确认：

```bash
python3 tools/one_click_flash.py --show-config
```

若设备不在默认段，用命令行指定即可（下载源 IP 会自动跟随 PC IP）：

```bash
python3 tools/one_click_flash.py --pc-ip 192.168.1.231 --ip 192.168.1.1
```

也可在 `tools/flash_config.json` 里集中配置（可选，存在即生效；命令行参数优先级更高）：

```json
{
  "pc_ip": "192.168.1.231",
  "netmask": "255.255.255.0",
  "device_ip": "192.168.1.1",
  "server_ip": "",
  "device_ips": ["192.168.1.1", "192.168.1.29"]
}
```

`pc_ip` = PC 要设的地址；`device_ip` = 设备 telnet 地址（留空自动探测）；`server_ip` = 设备下载镜像时访问的 PC 地址（留空自动等于 `pc_ip`）；`device_ips` = 探测候选。脚本要求设备与 PC 在同一网段且地址不冲突。

> 注意：出厂默认固件的 br0 是 `192.168.1.1`，真机是靠串口加 `10.0.0.x` 别名才打通的；本脚本不包含"给设备加别名"这一步，因此只适用于设备已有一个与 PC 同网段地址的场景。

### 方法二：手动刷入（U-Boot + TFTP，或原厂 telnet）

需要更细致的控制、或一键脚本不适用时，按 **`build/out/full-flash/FLASH_GUIDE.md`** 操作，里面有两条完整路径和每一步命令：

- **U-Boot + TFTP 直刷**（接串口，最可靠）：`run upk` / `run upr` 写 k0/r0，切槽 `sw_active=0`；
- **从原厂系统 telnet 免 TTL 刷入**：`admin` / `TeleCom_1234` 登录拿 shell，`wget` 传镜像，`flash_erase` + `cat > /dev/mtdblockN` 写入，切槽重启。

建议刷机前先备份现有分区（指南中有步骤）。

---

## 刷完之后

1. 手机搜索 WiFi **`kzs`**，密码 **`12345678`**，应自动获取 `192.168.1.x` 地址并上网。
2. 浏览器打开 **`http://192.168.1.1`** 进入 LuCI 管理界面；串口/SSH 登录用户 `root`，无密码。
3. 配置（改密码、hostname、WiFi 设置等）重启后保留；根目录的 overlay 为 ext4，挂在 mtd8。

### 修改 WiFi 密码 / SSID

SSID 和默认密码由启动脚本 `/etc/init.d/wifi-kzs` 写入，可自行修改。串口或 SSH 登录后编辑该脚本，把 `wpa_passphrase=12345678`（以及 `ssid=kzs`）改成想要的值，然后重启生效：

```sh
vi /etc/init.d/wifi-kzs    # 改 wpa_passphrase / ssid（有两处：5G 与 2.4G，2.4G 是 kzs 那段）
reboot                     # 重启后自动按新配置起 WiFi
```

密码至少 8 位。改动写入 overlay，重启后保留；如需恢复默认，把值改回 `12345678` 即可。

自检命令（串口或 SSH）：

```sh
uptime                                   # 观察是否持续增长、不重启
pgrep -x dnsmasq                         # DHCP 服务进程
netstat -lnup | grep ':67'               # DHCP 监听端口
iw dev                                   # 查看 wlan1 是否为 AP / channel 6
cat /proc/cmdline | grep -oE 'root=[0-9:]+'   # 应为 root=31:5（r0）
```

---

## 切回原厂 / 回滚

原厂系统保留在 k1/r1。在 U-Boot 里切换活动槽即可回到原厂：

```
setenv sw_active 1
setenv sw_commit 1
saveenv
reset
```

切回 OpenWrt 则设 `sw_active=0`（一键脚本刷完默认就是 0）。切换只改启动槽，不破坏另一侧系统。

---

## 从源码构建

构建环境为 WSL/Ubuntu，OpenWrt 源码置于 `~/openwrt`，内核 6.18.55。简要流程：

```bash
bash tools/apply_dsa_patch.sh        # 打 rtl960x 子目标补丁
bash tools/wsl_setup_board.sh        # 加入本机型设备树与镜像定义
bash tools/fix_cmdline.sh            # 保留原厂 cmdline 的 mtdparts
bash tools/wsl_dl_8192cd.sh          # 拉取 Realtek 驱动源码
bash tools/wsl_copy_core.sh && bash tools/wsl_patch_src.sh
bash tools/wsl_make_wifikzs.sh       # 生成 WiFi 启动包
bash tools/wsl_build_image.sh && bash tools/build_wifi.sh
```

产出在 OpenWrt 的 `bin/targets/realtek/rtl960x/`，正式完整刷机包整理在 `build/out/full-flash/`。驱动移植到 6.18 所需的补丁与兼容层在 `tools/wsl_patch_*.sh`、`vendor/src/compat_618.h`。

---

## 目录说明

| 路径 | 内容 |
| --- | --- |
| `build/out/full-flash/` | **正式完整刷机包**（kernel.bin + root.bin + overlay + FLASH_GUIDE.md） |
| `build/bsp/` | 本机型设备树与镜像定义 |
| `build/pr20064.diff` | rtl960x 子目标补丁（PR #20064） |
| `docs/` | 原厂研究、免 TTL 刷入实证、刷机实战记录 |
| `vendor/` | RTL8192CD 驱动核心源码（已适配 6.18） |
| `tools/` | 刷机、串口、TFTP、镜像构建等脚本 |
| `dumps/` | 原厂分区备份与设备侧数据（含本机隐私，发布前需剔除） |
| `logs/` | 串口与 U-Boot 日志 |

开发与排错的过程记录见 `docs/` 和 `logs/`，普通使用者无需阅读。

---

## 已知限制与风险

1. 刷机前确认分区布局并做好备份；`dumps/`、`logs/` 含 MAC、校准数据等本机信息，公开发布前请剔除。
2. 切换 OpenWrt 后 PON / VoIP / TR069 等运营商业务需由原厂系统承担。
3. apk 访问官方源需 `--allow-untrusted`（镜像内只有构建时的公钥）。
4. 本项目仅用于个人设备的学习与研究，请遵守当地法规和运营商协议，不要用于绕过认证或盗用业务。

---

## 致谢与许可

- OpenWrt 项目及 rtl960x 子目标补丁作者（PR #20064 / BT-PON BT-G711AX）；
- `jameywine/GPL-for-GP3000` 提供 RTL8192CD 驱动源码；
- Realtek 提供的 GPL 驱动与固件二进制；
- 同学姚子谦。

OpenWrt 内核与驱动源码遵循 GPL；原厂固件、校准数据和运营商配置不得随本工程再分发。
