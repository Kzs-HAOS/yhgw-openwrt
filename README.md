# 中国电信定制版 PT925G（RTL9607C）OpenWrt

> **全网首发** · Linux 6.18.55 · LuCI · apk · firewall4 / nftables · 2.4G WiFi · dnsmasq

本项目把 OpenWrt 移植到国内常见的**中国电信定制版 PT925G 天翼网关**（Realtek RTL9607C，原厂 Luna SDK）上。提供**完整可刷镜像**：刷入后即是一套正常工作的 OpenWrt 系统——能启动、4 个 LAN 口可用、2.4G WiFi 可连、手机自动获取 IP、LuCI 管理界面可开、配置重启不丢。

刷机只占用设备的 A/B 双系统中的**一个槽**，另一个槽的原厂固件完整保留，随时可以切回。

---

## 功能一览

| 功能 | 说明 |
| --- | --- |
| 系统 | Linux 6.18.55，squashfs 根文件系统 + ext4 overlay，配置持久化 |
| 有线网络 | 4 个 LAN 口（DSA 交换机），LAN 地址 `192.168.1.1` |
| 无线 | 双频同时工作，统一 SSID `kzs`（2.4G 信道 6 + 5G 信道 36 / 802.11ac），默认密码 `Km070919`（可自行修改，见下方），WPA2-CCMP，开机自启；该驱动两个频段共享 MIB，必须使用同一 SSID/BSSID，详见下方说明 |
| DHCP / DNS | 内置 dnsmasq，地址池 `192.168.1.100–240/24`，租期 12h，开机自启 |
| 管理界面 | LuCI（Web），浏览器打开 `http://192.168.1.1` |
| USB 存储 | 内置 USB2.0 Host + USB Mass Storage，插 U 盘约 3 秒自动挂载到 `/mnt/usb/<分区名>`，可读写；支持 FAT32 / exFAT / NTFS 文件系统（详见[使用 U 盘](#使用-u-盘)） |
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

正式镜像位于仓库根目录的 `firmware/`，**三个文件都要写入**：

| 文件 | 写入分区 | 物理地址 | MD5 |
| --- | --- | --- | --- |
| `kernel.bin` | k0 | `0x400000` | `c2eebafc9dd9431b9cfbf55ba9739a85` |
| `root.bin` | r0 | `0x800000` | `4043dc81001e2b23b62823ee7f4be3d2` |
| `overlay_ext4_clean.img` | rootfs_data (mtd8) | `0x2100000` | `7948da6dbc74b5449277c33ed655c17e` |

下载后先校验 MD5（Linux/macOS 用 `md5sum`，Windows 用 `certutil -hashfile <文件> MD5`）。

> `overlay_ext4_clean.img` 为 **88 MB**（写入 mtd8 后可用约 76 MB），这是配置持久化和后续装软件的存储空间；mtd8 分区物理大小为 90 MB。

> ⚠️ **必须刷 r0（k0/r0），不要刷 r1（k1/r1）。** 本机型的 r1 分区在内核里只有 6 MB，装不下 6.3 MB 的 `root.bin`，刷进 r1 会无法挂载根文件系统、反复重启。一键脚本已固定写 r0。

> `firmware/` 目录下只有上面三个镜像和 `FLASH_GUIDE.md`，都是刷机所需，没有其他文件。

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

需要更细致的控制、或一键脚本不适用时，按 **`firmware/FLASH_GUIDE.md`** 操作，里面有两条完整路径和每一步命令：

- **U-Boot + TFTP 直刷**（接串口，最可靠）：`run upk` / `run upr` 写 k0/r0，切槽 `sw_active=0`；
- **从原厂系统 telnet 免 TTL 刷入**：`admin` / `TeleCom_1234` 登录拿 shell，`wget` 传镜像，`flash_erase` + `cat > /dev/mtdblockN` 写入，切槽重启。

建议刷机前先备份现有分区（指南中有步骤）。

---

## 刷完之后

1. 手机搜索 WiFi：只有一个 **`kzs`**（2.4G 与 5G 共用同一 SSID/BSSID，客户端自行选择频段），密码 **`Km070919`**，应自动获取 `192.168.1.x` 地址并上网。
2. 浏览器打开 **`http://192.168.1.1`** 进入 LuCI 管理界面；串口/SSH 登录用户 `root`，无密码。
3. 配置（改密码、hostname、WiFi 设置等）重启后保留；根目录的 overlay 为 ext4，挂在 mtd8。

### 使用 U 盘

固件已内置完整 USB2.0 Host 控制器驱动与 USB Mass Storage（U 盘）支持，并由开机自启的 `usbmountd` 守护进程轮询挂载。把 U 盘插到设备 USB 口，约 3 秒内会自动把每个分区挂到 `/mnt/usb/<分区名>` 下（例如 `/mnt/usb/sda1`、`/mnt/usb/sda2`），**无需手动 mount，也不需要重启**。

**已验证正常支持的能力：**

| 项目 | 状态 |
| --- | --- |
| USB2.0 Host + U 盘识别 | 正常，插入后内核识别为 `/dev/sdX` 块设备 |
| 自动挂载 | 正常，约 3 秒轮询，按分区挂到 `/mnt/usb/<分区名>` |
| 读写 | 正常，挂载参数为 `rw,noatime`，可直接创建/修改/删除文件 |
| FAT32（vfat） | 支持，已实测读写通过 |
| exFAT | 支持，已实测读写通过 |
| NTFS（NTFS3 驱动） | 支持 |
| 热插拔 | 支持，拔出后再插入会重新自动挂载 |
| 多分区 U 盘 | 支持，每个分区单独挂一个目录 |

> 说明：文件系统识别为内核原生驱动（FAT32/exFAT/NTFS3），无需在设备上额外安装软件包。若 U 盘是 NTFS 且未能写入，可先把它格式化为 exFAT 或 FAT32，兼容性最好。

```sh
df -h | grep /mnt/usb          # 查看挂载点与容量
ls /mnt/usb/*                  # 查看 U 盘文件
touch /mnt/usb/sda1/test.txt   # 写入测试（路径按实际挂载点替换）
cat /mnt/usb/sda1/test.txt     # 读回确认
sync                           # 拔出前同步数据，避免掉数据
```

挂载由 `/etc/init.d/usb-mount`（开机 `S94`）启动的 `/usr/sbin/usbmountd` 完成；如需临时停止自动挂载，可执行 `/etc/init.d/usb-mount stop`。

### 修改 WiFi 密码 / SSID

SSID 和默认密码由启动脚本 `/etc/init.d/wifi-kzs` 写入，可自行修改。串口或 SSH 登录后编辑该脚本，把 `wpa_passphrase=Km070919` 改成想要的值，然后重启生效：

```sh
vi /etc/init.d/wifi-kzs    # 密码有两处：hw_mode=g 段是 2.4G，hw_mode=a 段是 5G
reboot                     # 重启后自动按新配置起 WiFi
```

**重要**：RTL8192CD 私有驱动的两个接口共用同一份全局 MIB（`/proc/wlan0/mib_staconfig` 与 `/proc/wlan1/mib_staconfig` 的 `dot11Bssid` / `dot11DesiredSSID` 完全相同），因此两个频段的 `ssid=` 与 `bssid=` **必须保持一致**，否则手机会把两个 beacon 合并成一个 BSS 并按最新 beacon 选错频段，出现随机 MAC 时必然 `ASSOCIATION_TIMED_OUT`。改 SSID 时两处 `ssid=` 都要改成同一个值，两处 `bssid=` 也要相同。密码至少 8 位。

密码至少 8 位。改动写入 overlay，重启后保留；如需恢复默认，把值改回 `Km070919` 即可。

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

构建脚本、驱动源码、原厂研究文档全部归档在 `source/`，普通使用者无需关心。简要流程（在 `source/scripts/` 下）：

```bash
bash apply_dsa_patch.sh        # 打 rtl960x 子目标补丁
bash wsl_setup_board.sh        # 加入本机型设备树与镜像定义
bash fix_cmdline.sh            # 保留原厂 cmdline 的 mtdparts
bash wsl_dl_8192cd.sh          # 拉取 Realtek 驱动源码
bash wsl_copy_core.sh && bash wsl_patch_src.sh
bash wsl_make_wifikzs.sh       # 生成 WiFi 启动包
bash wsl_build_image.sh && bash build_wifi.sh
```

产出在 OpenWrt 的 `bin/targets/realtek/rtl960x/`，整理后即为 `firmware/`。驱动移植到 6.18 所需的补丁与兼容层在 `source/scripts/wsl_patch_*.sh`、`source/vendor/src/compat_618.h`。

---

## 目录说明

| 路径 | 内容 |
| --- | --- |
| `firmware/` | **正式完整刷机包**（kernel.bin + root.bin + overlay + FLASH_GUIDE.md）——普通用户只需这里 |
| `tools/` | 刷机工具：一键脚本 `one_click_flash.py`、TFTP 脚本 `tftp_min.py` |
| `source/` | 源码构建链（开发用，普通用户无需阅读）：<br>`source/scripts/` 构建与排错脚本<br>`source/build/` 设备树与子目标补丁<br>`source/vendor/` RTL8192CD 驱动源码（已适配 6.18）<br>`source/docs/` 原厂研究、免 TTL 刷入实证、刷机实战记录 |
| `firmware/devtools/` | 开发工具集：mips_24kc 原生编译的 bash/nano/htop/curl/tmux 等 11 个工具 + 依赖库，已部署到本机 U 盘；含 Docker 不可行说明（详见[开发工具集](firmware/devtools/README.md)） |
| `firmware/app/` | **一键切换 App**：`hagateway-v1.0.apk`，把 lephone 手机在「智能手机」与「HomeAssistant 多模蓝牙网关」之间一键切换（切换不触碰 WiFi，详见[说明](docs/LEPHONE_HA_GATEWAY.md)）。源码已独立到 [kzs-mode-switch-app](https://github.com/Kzs-HAOS/kzs-mode-switch-app) |
| `docs/FINAL_ACCEPTANCE.md` | 最终验收说明：镜像 MD5、功能验收、双频 WiFi 已知限制、本机现场收尾配置（旁路由 / AdGuard Home）与回滚 |

更完整的验收与排障记录见 [`docs/FINAL_ACCEPTANCE.md`](docs/FINAL_ACCEPTANCE.md) 与 [`docs/WIFI_5G_DIAGNOSIS.md`](docs/WIFI_5G_DIAGNOSIS.md)。

---

## 已知限制与风险

1. 刷机前确认分区布局并做好备份；仓库已剔除含 MAC、校准数据等本机信息的调试日志与备份。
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
