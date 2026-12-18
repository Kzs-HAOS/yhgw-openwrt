# 最终验收说明（中国电信定制版 PT925G OpenWrt）

> 硬件：中国电信定制版 PT925G，Realtek RTL9607C，128 MB SPI-NAND + 512 MB RAM
> 仓库：https://github.com/Kzs-HAOS/yhgw-openwrt
> 更新日期：2026-12-14

---

## 一、结论

**当前状态：稳定可用，无需进一步改动。**

- **发布镜像**（`firmware/`，普通用户刷机即得）提供完整三件套，刷入后启动、LAN、DHCP、双频 WiFi、USB 存储、LuCI 均正常工作，配置重启不丢。
- **本机现场**在镜像之上以 ext4 overlay 增量方式做了旁路由收尾（静态 `10.0.0.2`、主机名、深色主题、AdGuard Home 全屋广告过滤），重启保留、重刷丢失，不随镜像分发。
- 双频 WiFi 默认密码均为 `Km070919`，已通过 Android 端到端实测确认密码正确。

---

## 二、发布镜像清单与校验

刷机须把三个文件写入同一套 k0/r0 槽（**不要写 r1**，r1 分区仅 6 MB，装不下 rootfs）：

| 文件 | 写入分区 | 物理地址 | 大小 | MD5 |
| --- | --- | --- | --- | --- |
| `kernel.bin` | k0 | `0x400000` | 4,024,157 B | `c2eebafc9dd9431b9cfbf55ba9739a85` |
| `root.bin` | r0 | `0x800000` | 11,177,984 B | `4043dc81001e2b23b62823ee7f4be3d2` |
| `overlay_ext4_clean.img` | rootfs_data (mtd8) | `0x2100000` | 92,274,688 B | `7948da6dbc74b5449277c33ed655c17e` |

校验：Windows `certutil -hashfile <文件> MD5`，Linux/macOS `md5sum <文件>`。

**GitHub 同步状态**：以上镜像已在 `main` 分支（提交 `5c71fda`），远端 blob 的 `root.bin` MD5 与本地一致。刷机方法见 `firmware/FLASH_GUIDE.md` 或一键脚本 `tools/one_click_flash.py`。

---

## 三、发布镜像已验收功能

| 项目 | 结果 | 说明 |
| --- | --- | --- |
| 启动 | 通过 | Linux 6.18.55，从 r0（`root=31:5`）启动，无 panic/Oops，uptime 持续增长 |
| LAN | 通过 | 4 口 DSA 交换机，镜像默认 LAN `192.168.1.1` |
| DHCP / DNS | 通过 | dnsmasq 开机 S50 自启，地址池 `192.168.1.100–240/24` |
| WiFi 2.4G | 通过 | `kzs`，信道 6，WPA2-CCMP，密码 `Km070919` |
| WiFi 5G | 通过 | `kzs-5g`，信道 36（5180 MHz，802.11ac），WPA2-CCMP，密码 `Km070919` |
| 双频并发 | 可用（有限制） | 两个独立 hostapd，详见第四节 |
| USB 存储 | 通过 | 开机 `usbmountd` 自动挂载到 `/mnt/usb/<分区名>`，rw；FAT32 / exFAT 已实测读写，NTFS 支持 |
| overlay 持久化 | 通过 | ext4 挂 mtd8，90 MB 分区，可用约 76 MB，配置/装软件重启不丢 |
| LuCI | 通过 | Web 管理界面，`http://192.168.1.1`（镜像默认），串口/SSH root 无密码 |

> 注意：镜像默认是 `192.168.1.1` 网段。本机现场的 `10.0.0.2` 是刷机后手工改的 overlay 配置，不是镜像默认，刷机用户不受影响。

---

## 四、双频 WiFi 限制与最终方案（重要）

1. **密码本身没问题**：`Km070919` 端到端验证可 `COMPLETED` 并拿到 IP。
2. **驱动层硬限制（已最终确认）**：RTL8192CD 私有驱动虽然创建了 `wlan0`(5G) / `wlan1`(2.4G) 两个 netdev，但两者**共用同一份全局 MIB**：`/proc/wlan0/mib_staconfig` 与 `/proc/wlan1/mib_staconfig` 的 `dot11Bssid`、`dot11DesiredSSID` 完全相同。因此不可能让两个频段维持不同 SSID/BSSID。
3. **旧方案的故障机理**：此前 2.4G 配 `kzs` / `00:e0:4c:81:86:86`，5G 配 `kzs-5g` / `02:e0:4c:81:86:87`，实际两个 beacon 都按 MIB 发成 `kzs-5g` + 同一 BSSID，只是分别在 2437/5180 MHz。手机扫描把它们合并成一个 BSS，并按最新 beacon 动态改写频段；一旦选中 2437 MHz 就向 5G 网络发 Assoc Request，AP 侧无 `RXDIAG`/`OnAssocReq`，手机报 `ASSOCIATION_REJECTION timedOut:true`。此前被误判为「驱动拒绝随机本地管理 MAC」，实测固定 MAC 也会在选错频段时失败，随机 MAC 只是更容易命中该状态。
4. **最终方案（已实机验证）**：双频统一 SSID/BSSID `kzs` / `02:e0:4c:81:86:87`，两个 hostapd 配置完全一致（仅 `hw_mode` / `channel` 不同）。手机扫描得到同一 BSS 的两个频段条目，任选其一均能完成关联；随机 MAC（如 `0a:83:e8:ce:c1:66`）无需任何手机侧设置即可 `COMPLETED`、拿到 IP、ping 网关 0% 丢包，60 秒观察不掉线。
5. **镜像同步**：该修复已写回 `build/wifi-kzs-5g.init` 与 `build/out/agh/www/wifi-kzs-bssidfix.init`，`source/scripts/repack_root_wifi5g.sh` 使用前者重打包 `firmware/root.bin`。现场设备通过完整 reboot 生效，未在运行中重启 hostapd。

---

## 五、本机现场收尾配置（overlay 增量，不随镜像分发）

以下均为刷机完成后在本机 ext4 overlay 上增量配置，重启保留、恢复出厂或重刷会丢失：

| 项目 | 现场值 | 说明 |
| --- | --- | --- |
| 网络 | 静态 `10.0.0.2/24`，网关 `10.0.0.1` | 旁路由角色，DHCP 由上游主路由提供，避免 IP 冲突 |
| 主机名 | `openwrt` | 镜像缺 `/etc/config/system` 导致默认 `(none)`，现场补齐 |
| Argon 主题 | 深色（dark） | `uci set argon.@global[0].mode=dark` |
| AdGuard Home | v1.0.2，Web `10.0.0.2:3000`，DNS `10.0.0.2:53` | 官方 MIPS 二进制，管理账号 `admin` / `Km070919`；上游 `223.5.5.5` / `119.29.29.29`，官方过滤列表约 20.4 万条 |
| 全屋过滤 | 主路由 `10.0.0.1` 的 dnsmasq 上游指向 `10.0.0.2` | IPv4/IPv6 客户端 DNS 均经 AGH，无需改 DHCP/IPv6 设置 |

- AdGuard Home 的完整部署/重装步骤与主路由 DNS 改动前备份保存在本机 `docs/` 下（`ADGUARD_HOME.md`、`router_10.0.0.1_dhcp_*`），含现场账号信息，未随公开仓库分发；上表已列出复现所需关键参数。
- AGH 二进制、配置和 init 脚本均在 `/opt/AdGuardHome/` 与 `/etc/init.d/adguardhome`（S95 自启）。
- 验证过滤：PC 发原始 DNS 包问 `10.0.0.1`，`doubleclick.net` / `google-analytics.com` 返回 `0.0.0.0`，`baidu.com` / `qq.com` 正常。

---

## 六、回滚

切回原厂（保留的 k1/r1 槽）：

```
setenv sw_active 1
setenv sw_commit 1
saveenv
reset
```

切回 OpenWrt：`sw_active=0`（一键脚本刷完默认即 0）。切换只改启动槽，不破坏另一侧系统。

---

## 七、已知边界

- 本镜像仅适用中国电信定制版 PT925G 同硬件（MIPS `mips_24kc`）。
- PON / OMCI / VoIP / TR069 依赖原厂闭源组件，未移植；运营商业务仍需原厂系统承担。
- apk 访问官方源需 `--allow-untrusted`。
- 刷机有风险，务必先备份原厂 `mtd0`~`mtd11`（可按需跳过 mtd0）。
- 本项目仅用于个人设备的学习与研究，请遵守当地法规和运营商协议。
