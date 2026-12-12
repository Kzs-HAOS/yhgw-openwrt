# FT fix 驱动 TFTP 内存启动验证方案（2026-12-09）

## 背景与决策

- 原方案 A（离线 e2fsck 修 overlay 再写回 Flash）经只读核查后前提不成立：
  - overlay (`/dev/mtdblock8`, mtd8 `rootfs_data`, 9 MB) 实际是 `rw` 挂载，但 **100% 满**（8.4M/8.4M）且 ext4 元数据损坏（inode #194 坏目录项、bitmap 847 vs 848，累计 79 次错误），实测写入 3 字节即失败；
  - `rootfs_data` 是 OpenWrt 运行时从 rootfs 分区切出的子分区，U-Boot 不识别，无法离线写回；
  - 直接覆盖会丢失当前 overlay 内全部配置（apk 修复、LuCI、网络、已部署的 ioctl 驱动）。
- 用户选择**改走 TFTP 内存启动验证**：完全不碰 Flash，断电即回原系统，风险最低。

## 已完成（纯准备，未碰设备）

1. 确认 WSL 构建树 `~/openwrt` 已含 FT fix 源码：
   - `phydm/phydm_interface.c` 有 `if (!dm || !dm->priv)` 空指针防护；
   - 驱动 `.ko` 含 ioctl 补丁符号 `rtl8192cd_siocdevprivate` @ `0x1d118`。
2. 发现现存 initramfs 镜像是 Dec 5 旧版，不含 FT fix → 重新编译：
   - 首次失败：WorkBuddy 沙箱注入的 PATH 含相对路径，触发 OpenWrt `find -execdir` 安全检查（非驱动问题）；
   - 用干净 PATH 重编成功（`MAKE_RC=0`），耗时约 66 秒。
3. 内核 `.config` 确认 `CONFIG_INITRAMFS_SOURCE` 指向 `root-realtek` 目录，该目录内 `rtl8192cd.ko` = 3,760,596 B，MD5 `904fbc3dbbf1fe22ccdefb20fedde893`，即 FT fix 版（stripped）→ 新镜像确实内含修复。
4. 新镜像已拷到 Windows：`build/out/openwrt-realtek-rtl960x-youhua_yhgw-initramfs-kernel-ftfix.bin`
   - 大小 8,218,732 B；MD5 `a2953cccbe1b420f85eabeeaf166cdd7`；uImage lzma，Load/Entry `0x80100000`。

## 待执行（需用户配合 reboot 进 U-Boot；不写 Flash）

### 阶段 1：PC 端起 TFTP 服务

```bash
cd 项目根
python tools/tftp_min.py --root build/out --ip 10.0.0.231
```
（服务根设为 `build/out`，镜像文件名 `openwrt-realtek-rtl960x-youhua_yhgw-initramfs-kernel-ftfix.bin`，注意是 `youhua_yhgw` 拼写，以实际文件名为准。）

### 阶段 2：串口进 U-Boot 并内存启动

用 `tools/enter_uboot4.py COM6` 打断自动启动，出现 `9607C/9603C#` 后执行：

```
setenv ipaddr 10.0.0.222
setenv serverip 10.0.0.231
tftpboot 0x82000000 <镜像文件名>
bootm 0x82000000
```

- 加载地址**必须 0x82000000**（0x80100000 会解压覆盖内核，见 logs/openwrt_ramboot.txt）。
- 镜像内 uImage 头 Load/Entry = 0x80100000 是正常的，bootm 会自动处理。

### 阶段 3：验证 panic 是否消除（⚠️ 原描述基于错误假设，见下方实测更正）

> **以下为执行前的设想，已被实测推翻，保留作记录：**
> "initramfs 是全新内存 rootfs，overlay 空且可写" —— 实测**不成立**。这个镜像启动后
> `/dev/mtdblock8`（flash 的坏 ext4）仍被挂为 `/overlay`，用户态 `/lib/modules` 被其中
> 的旧驱动覆盖。真正的实测与验证方法见 `ftfix_validation_result.md"。

1. 确认启动日志 `machine is Youhua YHGW`、内核 6.18.55。
2. 确认新驱动已加载：`lsmod | grep 8192d` / `cat /proc/modules | grep 8192d`，核对 MD5（能从系统读到文件时）。
3. ~~initramfs 是全新内存 rootfs，overlay 空且可写~~ —— 实测此假设错误。
4. 启动 WiFi，观察是否还触发原 panic 栈。

### 阶段 4：收尾

- 验证完成断电重启，因全程未写 Flash，设备回到原来的系统（ioctl 补丁版驱动、WiFi 自启禁用、overlay 满且损坏的状态不变）。
- 若验证通过，后续如何把 FT fix 固化到日常系统需另议（overlay 满的问题仍需解决，建议清理 overlay 内容而非整体写回）。

## 风险与注意事项

- 全程 `tftpboot`/`bootm` 只写 RAM，不写 Flash，断电即恢复，是本方案最大安全保障。
- 若 TFTP 下载失败，检查 PC 防火墙、网线、ipaddr/serverip；参考历史 `logs/tftp.log`。
- 进入 U-Boot 需要精确打断自动启动，用 `enter_uboot4.py` 比手敲更可靠。
- 不要把 initramfs 镜像用 `sysupgrade` 或 `nand write` 刷入 Flash。
