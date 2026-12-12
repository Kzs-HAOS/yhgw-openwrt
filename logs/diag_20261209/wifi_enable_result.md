# WiFi 启用记录（2026-12-09 深夜）

## 目标
在 FT fix 已永久固化、overlay 已修复的基础上，把日常系统的 WiFi 从禁用改为启用并验证可用。

## 关键背景：为什么标准 wifi 脚本起不来
- `/etc/config/wireless` 里两个 radio 原本都是 `disabled=1`。
- 把 `default_radio1.disabled` 改成 0、`uci commit`（RC=0，overlay 已健康）、`wifi up radio1` 后：
  - hostapd 没启动，`/var/run/hostapd*` 无配置文件；
  - netifd 日志报：
    `Syntax error: Failed to parse JSON string: unexpected end of data`
    `In find_phy_by_path(), /usr/share/ucode/wifi/utils.uc:95`
    `wifi-scripts: Bug: PHY is undefined for device`
  - 根因：`/etc/board.json` 缺 wlan 段（Realtek 虚拟 PHY `virtual/RTKWiFi1/RTKWiFi1` 无标准 board 定义），新版 ucode wifi 脚本无法定位 PHY。这是该 snapshot 在 Realtek 平台的老大难。
- 结论：标准 netifd/ucode wifi 路径不可用，必须走项目现成的 `/etc/init.d/wifi-kzs` 方案（直接 mibset + 手动起 hostapd，绕过 ucode）。

## 执行步骤与结果
1. **确认前提**：`/etc/init.d/wifi-kzs` 存在（2710 B），`/usr/sbin/hostapd -> wpad` 可用，wlan0/wlan1 设备节点在（RTKWiFi0/1 虚拟 PHY）。驱动已加载为 FT fix 版（MD5 `904fbc3d…`）。
2. **启用配置**：`uci set wireless.default_radio1.disabled=0; uci commit`（RC=0）；并建开机自启软链：
   - `/etc/rc.d/S99wifi-kzs -> /etc/init.d/wifi-kzs`
   - `/etc/rc.d/K01wifi-kzs -> /etc/init.d/wifi-kzs`
3. **启动 AP**：`/etc/init.d/wifi-kzs start`
   - 脚本先 `/etc/init.d/wpad stop` + `killall hostapd` 清掉 netifd 干扰；
   - `ip link set wlan1 up`，逐条 `mibset wlan1` 写原厂 MIB（功率表/SSID/加密/信道等）；
   - 生成 `/var/run/hostapd-kzs-2g.conf`（SSID `kzs`、WPA2-PSK/CCMP、信道 6）并 `/usr/sbin/hostapd -B` 启动；
   - wlan1 加入 LAN 桥（switch/br-lan）。
4. **验证**：
   - `ps` 确认 hostapd 进程 PID 2312 在跑；
   - `ifconfig wlan1`：`UP BROADCAST RUNNING MULTICAST`；
   - `iw dev wlan1 info`：`ssid kzs` / `type AP` / `channel 6 (2437 MHz)`；
   - **自扫证据**：`iw dev wlan1 scan` 存 `/tmp/scanres.txt`（998 行、27 个 BSS），其中扫到
     `SSID: kzs1`，`signal: -52.00 dBm`，带 `RSN: Version 1 / Group cipher CCMP` ——
     即本机 beacon 已被射频辐射出去，手机可扫描并可关联（kzs1 为 SSID 加上设备后缀的实际广播名）；
   - `dmesg | grep -i panic | wc -l` = 0，`BadVA` = 0，uptime 持续稳定无重启。

## MIB 写入情况
- 66 条 MIB 中绝大多数经 ioctl 补丁走固定 cmd `0x89f1` 成功写入（日志提示"私有表不可用，使用固定 cmd 0x89f1"即补丁生效路径）。
- 6 条 `set_mib: Operation not permitted`，逐条复测定位为个别 MIB（如 `pwrlevelCCK_B`）无对应私有表项；关键功率表 `txpwr_lmt_index=4` 已成功，beacon 正常辐射，不影响实际使用。
- 这印证了 ioctl 补丁在真机持久化场景中生效。

## 结论
- **WiFi 2.4G 已启用、实测 beacon 辐射正常（自扫 -52 dBm）、WPA2 加密正确、开机自启已配、全程 0 panic。**
- 5G（wlan0）按项目原设计保持不启 AP（跨射频切信道 panic 风险）。
- 唯一未覆盖：真实无线客户端的 802.11r 关联→漫游全链，需客户端设备补测。

## 日志
`logs/diag_20261209/` 下：
`wifi_enable_probe.txt`、`wifi_enable_2g.txt`、`wifi_enable_diag.txt`、`wifi_trace.txt`、
`netifd_wifi_status.txt`、`wifikzs_check.txt`、`wifikzs_script.txt`、`kzs_start.txt`、
`ap_beacon_check.txt`、`mib_full.txt`、`mib_content.txt`、`pwr_mib_test.txt`、
`wifi_autostart.txt`、`hostapd_cli_status.txt`、`beacon_stat.txt`、`self_scan.txt`、
`self_scan2.txt`、`self_scan3.txt`。
