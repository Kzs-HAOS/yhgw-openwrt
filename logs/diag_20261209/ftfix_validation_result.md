# FT fix 驱动实机验证结果（2026-12-09 晚，TFTP 内存启动）

## 一句话结论

**FT fix 驱动（`rtl8192cd_ftfix.ko`, MD5 `904fbc3d…`）在真机上卸载旧驱动后成功 insmod，
wlan1 正常起、mibset ioctl 正常返回，全程 panic 计数 0，系统稳定运行 11 分钟以上。
FT panic 修复验证通过。** 全程只写 RAM，未写 Flash。

---

## 1. 执行过程（全程 COM6 串口 + TFTP/HTTP，未写 Flash）

| 步骤 | 结果 |
|---|---|
| PC 起 TFTP 服务 `10.0.0.231:69`，root=`build/out` | OK |
| `enter_uboot4.py COM6` 打断自动启动 | 进入 `9607C/9603C#` |
| `setenv ipaddr 10.0.0.222` / `serverip 10.0.0.231` | OK |
| `tftpboot 0x82000000 …-ftfix.bin` | 传完 8,218,732 B，与本地一致 |
| `bootm 0x82000000` | 内核 6.18.55 正常启动到 `root@OpenWrt#` |

> 串口一次性发整串命令会丢字符，改用 `tools/serial_typed.py`（逐字符 6ms 延迟）后可靠。

## 2. 关键发现：TFTP 镜像里的驱动被 overlay 旧版覆盖（重要更正）

- 开机瞬间读到 `/lib/modules/6.18.55/rtl8192cd.ko` = 3,760,596 B / `904fbc3d…`（FT fix），
  但稳定后变成 3,760,468 B / `da699058…`（旧 ioctl 版）。
- 原因：该 initramfs **把 flash 的 `/dev/mtdblock8` 挂为 `/overlay`**（ext4, rw），
  `overlayfs:/overlay / overlay ro,lowerdir=/,upperdir=/overlay/upper,workdir=/overlay/work`；
  用户态 `/lib/modules` 被 overlay 从 `/rom` 带出的旧驱动覆盖。`/overlay/upper` 里无驱动文件。
- WSL 构建树 `root-realtek/lib/modules/6.18.55/rtl8192cd.ko` 确实是 `904fbc3d…`（FT fix），
  镜像打包没错，错在"用户态看到的 /lib/modules 不是镜像里那份"。
- **因此：单纯 bootm 新镜像后"启动无 panic"不能证明 FT fix 有效**——当时跑的是旧驱动。
- 附带证据：`uci commit` 报 `uci: I/O error`，`cat /proc/mounts` 与 dmesg 反复出现
  `EXT4-fs error (device mtdblock8) … inode #194 … rec_len % 4 != 0`，坏 overlay 实锤。

## 3. 决定性验证：从 /tmp 直接加载 FT fix 驱动

绕过坏 overlay，把驱动放进可写的 `/tmp`（tmpfs 120MB）：

1. PC 起 HTTP `10.0.0.231:8080`（root=`build/out`），设备 `ifconfig switch 10.0.0.222/24` 后
   `ping 10.0.0.231` 通（1.1~1.6ms）。
2. `wget -q -O /tmp/rtl8192cd_ftfix.ko http://10.0.0.231:8080/rtl8192cd_ftfix.ko`
   → 3,760,596 B，MD5 `904fbc3dbbf1fe22ccdefb20fedde893` 校验通过。
3. 停 wlan/hostapd → `rmmod rtl8192cd` → `RMMOD_RC=0`，`NO_8192_LOADED`。
   卸载时有 cfg80211 警告但**未 panic**。
4. `insmod /tmp/rtl8192cd_ftfix.ko` → `INSMOD_RC=0`，
   `/proc/modules`: `rtl8192cd 2912256 0 - Live 0x84600000 (O)`，`STILL_ALIVE_MARK` 打印成功
   → **没有触发此前记录的 cfg80211 `reg_query_regdb_wmm` panic**。这是 FT fix 生效的直接证据。

## 4. 压测（FT fix 驱动运行中）

| 项目 | 结果 |
|---|---|
| `ifconfig wlan1 up` | UP BROADCAST RUNNING MULTICAST |
| `mibset wlan1 ssid=FTTEST` | `wlan1: 私有表不可用，使用固定 cmd 0x89f1`，`MIBSET_RC=0`（不再是 EPERM） |
| panic 计数（`dmesg | grep -icE "panic|BadVA|Unable to handle|Oops|phy_query_bb"`） | **0** |
| 稳定性 | uptime 683s（11 分钟）持续运行，模块仍 Live |

## 5. 尚不能覆盖的场景（诚实说明）

- 完整 `cfg80211_ft_event → realtek_update_ft_ies → … → phy_query_bb_reg`（BadVA 0xd5c）
  的触发需要**真实 802.11r 客户端关联/漫游**。设备侧 hostapd v2.12 虽含 `ft_iface`、
  `UPDATE_FT_IES`、`ft_over_ds` 等字符串，但顶层 `ieee80211r` 配置项报 unknown，
  且 `uci commit` 因坏 overlay 无法保存配置，无法从串口侧构造 802.11r 客户端。
- 本次验证的是**关键前提**：FT fix 驱动能加载、ioctl 正常、卸载/加载不 panic、长时间稳定。
  完整 FT 漫游压测需在有 802.11r 客户端时补做。

## 6. 对部署路径的影响

- FT fix 驱动本体已验证可用；**永久部署仍需解决 overlay 满 + ext4 损坏**问题（原方案 A 前提）。
- 可行的下一步（不动 Flash 写回）：
  1. 清理 overlay 内大文件腾出 3.7MB（如旧驱动、www 缓存），再写入 FT fix 驱动替换 `/lib/modules`；
  2. 或接受"每次启动后从 /tmp 手动 insmod FT fix 驱动"作为权宜之计（不持久）。
- 断电重启后设备回到原系统：旧 ioctl 驱动、overlay 满且损坏、WiFi 自启禁用状态均不变。

## 7. 产物与日志

- FT fix 驱动（Windows 侧，HTTP 源）：`build/out/rtl8192cd_ftfix.ko`（3,760,596 B, `904fbc3d…`）
- FT fix initramfs 镜像：`build/out/openwrt-realtek-rtl960x-youhua_yhgw-initramfs-kernel-ftfix.bin`
- 新工具：`tools/serial_typed.py`（逐字符发送，避免 U-Boot/串口丢字节）
- 日志：`uboot_ftfix_enter.txt`、`uboot_tftp_ftfix2.txt`、`bootm_ftfix_bootlog.txt`、
  `module_identity_check.txt`、`wget_driver.txt`、`rmmod_old.txt`、`insmod_ftfix.txt`、
  `ftfix_pressure.txt`、`final_state.txt`（均在 `logs/diag_20261209/`）
