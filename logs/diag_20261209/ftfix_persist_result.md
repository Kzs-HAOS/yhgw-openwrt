# FT fix 驱动永久固化完成（2026-12-09 21:xx）

## 一句话结论

**FT fix 驱动已永久写入日常系统 Flash 并开机自动加载，overlay 从 100% 满 + ext4 损坏修复为健康 62%，
配置零丢失，panic/EXT4 错误全为 0，系统稳定运行。用户选择的"先备份再固化"方案完整落地，全程有可回滚安全网。**

---

## 1. 背景

- 上一阶段（见 `ftfix_validation_result.md`）已证明 FT fix 驱动在内存里有效，但断电后日常系统仍加载旧驱动 `da699058`。
- 障碍：日常系统 overlay（`/dev/mtdblock8`, 9MB）100% 满 + ext4 元数据损坏（inode #194 目录 / inode #195 旧驱动 extent 坏），无法写入。
- 用户明确选择：**先备份再固化**（要能把修复真正落地到开机即用，且可回滚）。

## 2. 备份（安全网，已完成）

从 TFTP 内存系统只读导出，经 nc 传到 PC `dumps/backup_20261209/`：

| 文件 | 大小 | MD5 | 校验 |
|---|---|---|---|
| `mtd8_full.img` | 9,437,184 B | `6eef0144e43b24355b3d2766a41f444c` | PC 侧与设备侧**一致** |
| `config.tgz` | 19,115 B | `c1a18ac5b873f455061404f09b93c328` | 含 11 个 /etc/config、apk 修复、shadow/passwd 等 |

即使写回失败，可用这份完整回滚。

## 3. 损坏根因（精确定位）

WSL e2fsck + debugfs 查明，损坏高度集中：

- **inode 195** = 旧驱动 `/upper/lib/modules/6.18.55/rtl8192cd.ko`，大小 3,760,468 B，extent tree 坏、`i_blocks=7360` 应为 0 → 块被锁死，这就是 overlay"100% 满"（实际 du 仅 1.6M）的根因。
- **inode 194** = 目录 `/upper/lib/modules/6.18.55`，目录块损坏（日志里的 inode #194）。
- 配置（etc/www/apk）在别的 inode，**完好无损**。

关键判断：坏的正是要被替换的旧驱动本身，修复丢弃它零损失。

## 4. 构建修复镜像（WSL，不动设备）

1. 在备份副本上 `e2fsck -fy`：清坏 extent、重建目录、回收块位图（free 从 1 → 1768），复检 `RC=0` 干净。
2. 挂载镜像，把 FT fix 驱动写入 `/upper/lib/modules/6.18.55/rtl8192cd.ko`，清理 0 字节残留 `rtl8192cd_fix.ko`。
3. 卸载后再 `e2fsck -fy` 修掉 orphan 残留，复检 `RC=0` 完全干净。
4. 最终镜像：`dumps/backup_20261209/mtd8_fixed_ftfix.img`（9,437,184 B，MD5 `ce5192cc42a09f02d593b5b9bc8fc237`），
   内含驱动 MD5 `904fbc3d…`、11 个配置完好。

## 5. 写回 Flash（U-Boot 离线写，最安全）

关键事实：U-Boot 分区表里**没有** `rootfs_data`，它是 Linux 从 `rootfs2`(r1, `0x1b00000`,15M) 尾部切出的子分区，
物理地址 `0x2100000–0x2a00000`（9MB）。

1. **地址验证（只读）**：TFTP 加载原始备份到 `0x83000000`，`spi_nand read 0x82000000 0x2100000 0x900000` 读回 flash，
   `cmp.b` 对比——前 1072 字节（含 ext4 超级块与 UUID/卷标）完全一致，仅 `0x430` 处 4 字节文件系统状态标记不同（挂载态差异）。
   确认地址 `0x2100000` 正确。
2. TFTP 加载修复镜像到 `0x83000000`（9,437,184 B）。
3. `spi_nand erase 0x2100000 0x900000`（72 块擦除）+ `spi_nand write 0x83000000 0x2100000 0x900000`。
4. **回读验证**：再次 `spi_nand read` + `cmp.b` 对比 → `CMP_RC=0`，flash 内容与镜像逐字节完全一致。

## 6. 日常系统验证（重启后，决定性）

`boot` 正常启动，登录 `root@OpenWrt`（无密码警告 → shadow 配置恢复成功）：

| 项目 | 结果 |
|---|---|
| `/lib/modules/6.18.55/rtl8192cd.ko` | 3,760,596 B，MD5 `904fbc3dbbf1fe22ccdefb20fedde893`（FT fix）✓ |
| 驱动加载 | `rtl8192cd 2912256 0 - Live 0x84000000 (O)` ✓ |
| overlay | `5.1M/8.4M, 62%`（原来 100% 满，腾出 3.1M）✓ |
| ext4 挂载 | `mounted filesystem bc5e7aa0-... r/w` ✓ |
| `dmesg panic` / `BadVA` / `EXT4-fs error` | **0 / 0 / 0** ✓ |
| 稳定性 | uptime 194s+ 无重启 ✓ |
| 配置 | 11 个 /etc/config 全在，apk world 修复保留 ✓ |

## 7. 状态说明（12-09 深夜更新：WiFi 已启用）

- **WiFi 已启用并实测可用**（详见 `wifi_enable_result.md`）：
  - `/etc/config/wireless` 里 `default_radio1.disabled=0`；
  - 走项目现成的 `/etc/init.d/wifi-kzs` 方案（标准 ucode wifi 脚本因 `/etc/board.json` 缺 wlan 段而报 `PHY is undefined`，不可用，故绕过）；
  - 已建开机自启软链 `/etc/rc.d/S99wifi-kzs` + `K01wifi-kzs`；
  - hostapd 在跑（SSID `kzs`、WPA2-CCMP、信道 6），wlan1 `UP BROADCAST RUNNING`；
  - **自扫扫到本机 beacon：SSID `kzs1`、信号 -52 dBm、RSN/CCMP** → beacon 确实辐射，手机可扫到可连；
  - 全程 panic=0 / BadVA=0，uptime 持续稳定无重启。
- 只启用了 2.4G（wlan1）。5G（wlan0）按项目原设计不启 AP——驱动跨射频切信道会命中未注册 RF 操作而 panic。
- 一条 MIB（`pwrlevelCCK_B`）仍报 EPERM，但关键功率表 `txpwr_lmt_index` 已成功，beacon 正常辐射，不影响使用。
- 完整 802.11r 客户端漫游场景仍需真实客户端补测。

## 8. 产物与日志

- 备份：`dumps/backup_20261209/mtd8_full.img`、`config.tgz`（回滚安全网）
- 修复镜像：`dumps/backup_20261209/mtd8_fixed_ftfix.img`（MD5 `ce5192cc…`）
- 日志（均在 `logs/diag_20261209/`）：
  `backup_create.txt`、`backup_errors.txt`、`uboot_before_write.txt`、`uboot_tftp_orig.txt`、
  `uboot_addr_verify.txt`、`uboot_sb_compare.txt`、`uboot_tftp_fixed.txt`、`uboot_flash_write.txt`、
  `uboot_reread_verify.txt`、`daily_bootlog.txt`、`daily_verify3.txt`、`daily_final_check.txt`
- 新工具：`tools/serial_typed.py`（逐字符发送防丢字节）

## 9. 收尾建议

- 可停止后台 TFTP（task L5YCzi）与 HTTP（task 17vxIL）服务。
- 保留 `dumps/backup_20261209/` 作为回滚备份，勿删。
