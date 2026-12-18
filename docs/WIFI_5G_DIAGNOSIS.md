# 5G WiFi 诊断与启用说明

## 结论

5G WiFi **已修复并默认启用**。信道 36（5180 MHz，802.11ac），2.4G 信道 6。由于 RTL8192CD 私有驱动的两个接口共用同一份全局 MIB，双频必须使用**统一 SSID/BSSID**：当前均为 `kzs` / `02:e0:4c:81:86:87`，密码 `Km070919`。客户端自行在 2.4G / 5G 之间选择，随机 MAC 也可直接连接。

## 硬件与驱动

- 双射频、单芯片 RTL8822BE（PCIe），驱动 `rtl8192cd.ko`（GOOD 版 MD5 `38d67e3241e9eec4e4b8835fd71f8ae5`）。
- 两个独立 phy：
  - `phy1 / wlan1` = 2.4G（8192E，Band 1，2412–2472 MHz）
  - `phy0 / wlan0` = 5G（8822B，Band 2，5180–5775 MHz，支持 VHT/802.11ac）
- 两口 MAC 地址相同（单卡双频），开机脚本原先只初始化 wlan0、不启 AP。

## 为什么之前 5G 不可用（根因）

`wifi-kzs` 启动脚本历史上只在 wlan1（2.4G）写 MIB + 起 hostapd，wlan0（5G）仅 `ip link set up` 但不启 AP，所以 5G 从未发射 beacon，手机扫不到。

历史上不启用 5G 有两个顾虑，本次逐一验证并推翻：

1. **"启 5G 会 panic"** —— 旧 panic（`cfg80211_ft_event → SwChnl → config_phydm_switch_band_8822b`）的真因是 wlan0 未初始化，早在 12-12 已通过"取消 wlan0 up 注释"修复。本次起 5G AP 后 90 秒观察 panic 计数恒为 0，未复现。
2. **"5G 功率表写不进、beacon 无法辐射"** —— `mibset wlan0` 的所有私有 MIB 都返回"私有表不可用，使用固定 cmd 0x89f1"，功率表确实写不进。但驱动有 `CONFIG_BAND_5G_ON_WLAN0` 路径：hostapd 用 `hw_mode=a` 启动时会**自动**完成 5G 频段配置，无需 mibset。实测 `/proc/wlan0/stats` 的 `beacon_ok` 持续增长（90 秒 +929），证明 beacon 由硬件 DMA 正常辐射，无需手工写功率表。

## 修复方法

在 `/etc/init.d/wifi-kzs`（overlay 持久层）里，保留原样 2.4G 全部 MIB 参数，追加：

1. 5G hostapd 配置 `/var/run/hostapd-kzs-5g.conf`（`interface=wlan0`、`hw_mode=a`、`channel=36`、`ssid=kzs`、`bssid=02:e0:4c:81:86:87`、WPA2-CCMP）。2.4G 配置也使用完全相同的 `ssid=` / `bssid=`。
2. 启动第二个 hostapd 进程（与 2.4G 各自独立，避免多射频合在一个进程里只有最后一个 start_ap 生效的问题）。
3. 把 wlan0 和 wlan1 一起并入 LAN 桥 `switch`，让 5G 客户端拿到同段 IP。

## 验证结果（重启后）

| 项目 | 结果 |
| --- | --- |
| wlan1 (2.4G) | `kzs` / AP / channel 6 / BSSID `02:e0:4c:81:86:87` |
| wlan0 (5G) | `kzs` / AP / channel 36 (5180 MHz) / BSSID `02:e0:4c:81:86:87` |
| hostapd 进程 | 2 个（2.4G + 5G 各一） |
| 5G beacon | `beacon_ok` 持续增长（开机 68 秒已 372） |
| panic / Oops | 0 |
| 桥接 | switch 含 lan1-4 + wlan0 + wlan1 |
| 网络 | ping 10.0.0.2 通、LuCI HTTP 200 |

## 回滚

设备侧已备份 2.4G-only 原脚本：`/etc/init.d/wifi-kzs.bak_2g_20261214`。如需回退：

```sh
cp /etc/init.d/wifi-kzs.bak_2g_20261214 /etc/init.d/wifi-kzs
/etc/init.d/wifi-kzs restart
```

PC 侧备份在 `docs/wifi_backup_5g_20261214/`。

## 备注

- 若 5G 信号偏弱，可把 `channel=36` 换成 `40/44/48` 试不同信道；DFS 信道（52–140）带雷达检测，可能在部分地区被强制避让。
- 双频同 SSID 在此驱动上未验证，故用独立 SSID `kzs-5g`。
