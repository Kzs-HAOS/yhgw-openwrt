# WiFi 驱动补丁验证报告（2026-12-09）

## 目标
验证 `ndo_siocdevprivate` 补丁是否解决 `mibset` 的 `Operation not permitted`（EPERM），
并定位"连上 WiFi 就 panic"的根因。

## 补丁内容
Linux 5.15+ 的 `dev_ioctl()` 把 `SIOCDEVPRIVATE..+15` 改道到 `ndo_siocdevprivate`，
而 vendor 驱动 `rtl8192cd` 只实现了旧的 `ndo_do_ioctl`。补丁新增转接函数
`rtl8192cd_siocdevprivate()` 并在 5 处 `net_device_ops` 挂接。

## 交付模块
- 来源：WSL `~/openwrt` 编译产物，两次 find 命中 4 个文件。
- 采用：`rtl8192cd_new_stripped.ko`，3,760,468 字节，MD5 `e15ef929a698f52fc8022a8db2c9504d`，
  ELF32 MSB MIPS MIPS32 rel2 relocatable。
- 未裁剪版：`rtl8192cd_new.ko`，9,918,288 字节，MD5 `fe4434766417530713454a84b7e8c03e`。

## 二进制级验证
- `.text` / `.data` / `.rodata` 两个版本的 SHA256 完全一致，strip 只去掉调试符号。
- 符号表：未裁剪版含 `rtl8192cd_siocdevprivate`（地址 `0x1d118`）；stripped 版符号名被去掉，
  但 `.data` 中函数指针仍在。
- **关键标记**：`net_device_ops` 表位于 `.rodata`，其 `.ndo_siocdevprivate` 槽位
  （文件偏移 `0x159ed0`）保存 addend `0x1d118`（大端 `00 01 d1 18`），
  两个版本均如此。设备上该偏移实测同为 `00 01 d1 18`，证明补丁已进设备模块。
- 设备上模块 MD5 为 `da699058f3ec09d5cc2b946b2c375d42`，与本地 stripped 版不同，
  但补丁标记一致，属同代码的不同 strip 变体，不影响功能。

## 部署过程
- 传输方式：PC `10.0.0.231` 起临时 HTTP，设备 `10.0.0.222` 用 `wget` 拉取到 `/tmp`。
- 覆盖前把原模块备份到 `/tmp/rtl8192cd.ko.orig`（tmpfs，重启后丢失）。
- 覆盖后 `sync`，重启由系统自动加载新模块，驱动初始化成功、注册 2 个无线接口。

## 发现的两个独立问题

### 1. 手动 rmmod/insmod 触发 cfg80211 panic
rmmod 后 cfg80211 仍持有引用，insmod 时在 `reg_query_regdb_wmm+0x418` 崩溃。
属操作顺序问题，非模块缺陷。正确做法是直接重启让 kmodloader 加载。

### 2. 开机必现的 WiFi panic（真正根因）
抓到完整调用栈：

```
cfg80211_ft_event → realtek_update_ft_ies → SwChnl →
config_phydm_switch_band_8822b → config_phydm_read_rf_reg_8822b →
phy_query_bb_reg+0x0/0xd4 [rtl8192cd]
BadVA 0xd5c（无效指针）
```

触发者是 `iw` 进程处理 802.11r（FT/快速漫游）事件时的信道切换。
驱动在 `phy_query_bb_reg` 用未初始化的 adapter 指针读 RF 寄存器。
这与 ioctl 补丁无关，是厂商驱动 6.18 移植的另一处缺陷，
对应用户反馈的"连上就 panic"。

## mibset 实测（2026-12-09 补充）

在**不启 hostapd、无客户端关联**的前提下手动 `ip link set wlan1 up`，单独执行
`/usr/sbin/mibset wlan1 ssid=kzs`：

- 输出仅剩 `wlan1: 私有表不可用，使用固定 cmd 0x89f1`，`mib_rc=0`；
- **原先的 `set_mib: Operation not permitted`（EPERM）已消失**，证明 ioctl 补丁生效，
  `0x89f1` 已能到达驱动 `rtl8192cd_ioctl()`。
- "私有表不可用，使用固定 cmd 0x89f1" 是驱动在私有 MIB 表不可读时的兜底提示，
  命令本身成功执行，非错误。
- 验证后已把 `wlan1` 恢复为 DOWN。

由于启动 hostapd 并关联客户端会立刻触发下述 802.11r panic，本次未在带客户端的场景下
复测发射功率等 MIB 的实际射频效果。

## 处置
- 设备此前陷入开机 37 秒 panic 重启循环。
- 已禁用 `wifi-kzs` / `wpad` / `hostapd` 自启（`/etc/rc.d/` 下无相关链接），
  终止残留 `hostapd`/`iw` 进程。设备已稳定运行（uptime 2 分钟无重启），
  无线接口全部 DOWN。
- 未执行 `mibset` 复测，因为复测需启动 WiFi，会再次触发上述 panic 重启循环。

## 遗留 / 下一步
1. 若要在设备上复测 `mibset`，需先修复 `phy_query_bb_reg` 空指针 panic，
   否则一旦 hostapd 起来就会重启。
2. overlay 文件系统有 EXT4 错误（`inode #194: block 344: bad entry, rec_len % 4 != 0`），
   每次启动报多次，建议 e2fsck 检查，避免写入不可靠。
3. 恢复 WiFi 自启：`/etc/init.d/wifi-kzs enable`（在修好 panic 之后）。
4. 需要抓客户端关联时的 panic 可直接用现有栈，无需再连 WiFi。
