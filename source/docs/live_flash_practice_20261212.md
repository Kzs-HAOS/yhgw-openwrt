# 真机实战记录：进原厂系统 + 免拆刷入方案验证（2026-12-12 20:00-20:17）

## 已完成（全部真机实证，非静态分析）

### 0. 刷机前备份（全部 MD5 双端校验通过）
见 `dumps/live_backup_20261212/BACKUP_MANIFEST.md`：
- `config_backup.tar` 3498B `3b80b5ee...`
- `mtd8_overlay_20261212.img` 9437184B `b2ef902f...`（OpenWrt 全部数据/配置）
- `mtd1_env_20261212.bin` 131072B `1a1f7cd0...`（U-Boot env）

### 1. 当前机器状态
- 串口 COM6 在线；机器原先跑 OpenWrt SNAPSHOT 内核 6.18.55（槽1 k1/r1，`root=31:7`）
- 网络：机器 switch 10.0.0.222/24，PC 10.0.0.231，双向 ping 通
- U-Boot env：`sw_active=1 sw_commit=1 sw_tryactive=2`；`sw_version0=V3.00.925R1002`（槽0）、`sw_version1=V3.00.925R1003`（槽1）

### 2. 用 TTL 进入原厂系统（成功）
- U-Boot 下 `printenv` 摸清引导映射：
  - `b0`→k0(0x400000)+`mtdparts0` root=31:5=r0 → **槽0 原厂**
  - `b1`→k1(0x1700000)+`mtdparts1` root=31:7=r1 → **槽1 OpenWrt**
  - `bootcmd=run b1; run b0`（先 OpenWrt 后原厂）
- U-Boot 执行 `run b0` → 原厂内核（lzma 3.6MB，2020-04-13）校验 OK 并启动
- 原厂系统确认：`/etc/version = V3.00.925R1001`，内核 `3.18.24 [luna SDK V3.1.0]`，
  完整串 `SN_925_RTL960x-IAD_V5.1.00_V3.00.925R1003_XXXXXXXXXXXX`
- 原厂 br0 = `10.0.0.29`（MAC <本机MAC>）

### 3. telnet 免拆链路（打通，但有关键限制）
- 原厂 `inetd` 在跑，`/etc/inetd.conf` 有 `telnet ... /bin/login`，22/23 端口 LISTEN
- 但 `iptables` 的 `telnet_account` 链有 3 条 `DROP tcp dpt:23` → 外部连不上
- 从串口 root shell `iptables -F telnet_account` + `iptables -I INPUT 1 -p tcp --dport 23 -j ACCEPT` → **PC telnet 10.0.0.29:23 连上了**（出现 Login:）——这一步等价于隐藏页开关的底层动作
- **账号真相**（重要修正，之前研究文档写错）：
  - 串口 console 账号 = `admin/1234`（走 `/etc/passwd`）
  - **telnet 账号 = `admin/TeleCom_1234`**（走 DBus `com.ctc.igd1.Telnetserver/Accounts/1,2` 的 `TelnetAccount.UserName/Password`，LAN/WAN 两条都是这个）
  - 超管 web = `telecomadmin/nE7jA%5m`
  - 登录锁定文件 `/var/telnetd.lock`（连续错 3 次触发，删除即解锁）
  - `/tmp/debug_ignore_login_auth` 后门标记存在但对本机型 telnet 未生效
- **关键限制**：telnet 用 `admin/TeleCom_1234` 登录成功，但进的是**运营商受限 shell**（白名单式），任何 mtd/wget/cat/ls/sh 都报 `command is not allowed`。`su` 在白名单但密码（1234/TeleCom_1234/nE7jA%5m/070919）全部错误。
  → 结论：**该电信网关的 telnet 本身是诊断受限 shell，不能直接用它刷机**。

### 4. Web 隐藏页路径（受阻）
- 隐藏页实体确认存在：`/home/httpd/web/bd/modify_hide.asp`（3040B），表单 `POST /boaform/formTelnetEnable`，字段 `telneten`、`postSecurityFlag`（`postTableEncrypt` 加密）
- 障碍1：原厂 boa 的 80 端口被 OpenWrt 残留的 uhttpd（`/usr/sbin/uhttpd -h /www`，来自 framework lxc 容器）抢占，且 uhttpd 被反复自动重启，PC 访问 80 始终是 LuCI 页面
- 障碍2：表单有 `postSecurityFlag` 加密，直接构造 POST 不生效

### 5. 第二轮实战（复位后重进原厂，20:26-20:35）——重大新发现 + 环境退化
- 用户物理复位后机器正常引导回 OpenWrt（槽1），shell 正常、WiFi 驱动无 panic（修复固化有效）
- 再次 U-Boot `run b0` 进原厂，确认原厂 br0=10.0.0.29 存活、OpenWrt 的 10.0.0.222 已断
- **用 `/sbin/mib` 工具 dump 全部 MIB（`mib all cs`），grep telnet 得到决定性发现**（存 `dumps/live_backup_20261212/mib_all.txt`）：
  - `MIB_TELNET_USER=admin` / `MIB_TELNET_PASSWD=TeleCom_1234`（普通 telnet，受限 shell）
  - **`MIB_TELNET_CLI_USER=telecomadmin` / `MIB_TELNET_CLI_PASSWD=TeleCom_<MAC后6位>`（telnet CLI 账号，疑似完整 shell）**
  - `PROVINCE_TELNETCLI_ENABLE=0`（当前 Province 配置关闭；工厂模板 `config_FACTORY.xml` 里默认=1）
  - 密码 `TeleCom_<MAC后6位>` 尾段 = 机器 MAC `<本机MAC>` 后三段 → **每台机器密码不同，按 MAC 推导**
- 已执行 `mib set PROVINCE_TELNETCLI_ENABLE 1`（成功，且可逆改回 0）——等价于勾选隐藏页的 telnet CLI 开关
- **未完成验证**：设置后 framework 反复重启把 telnetd/shell 都踢掉，未能实测 CLI 账号是否真能拿到完整 shell

### 环境退化（必须记录）
- 原厂槽0 的 `/dev/mtdblock8`（framework）被之前 OpenWrt 使用污染，里面残留 OpenWrt 的 procd/uhttpd
- `saf` 服务管理器（PID 1 init 的子进程）不断 `Auto Starting Framework` 重新拉起 procd/uhttpd
- 后果：原厂 shell 会话在几十秒内从可用变为卡死（echo 只回显不执行），nc 推送失败，telnetd 反复掉线
- 上轮 `kill procd` 曾触发连锁重启导致 shell 卡死，本轮不改此法
- **结论：这套被污染的原厂环境不适合做 flash 写操作（风险不可控）**

### 6. 收尾：恢复稳定态（20:45，用户物理复位后确认）
- 用户第二次物理断电复位后，机器自动引导回 OpenWrt（槽1）
- 实测确认：`root@OpenWrt:~#` shell 正常、内核 `6.18.55`、`root=31:7`（r1）
- WiFi 接口 `wlan0 / wlan1`（含 `-vxd`）齐全，驱动加载正常、无 panic——之前修复无回归
- PC ping `10.0.0.222` 0% 丢包，网络正常
- **机器已恢复到日常可用的稳定状态，本轮实战收尾**

## 第五轮：从纯原厂备份整机恢复（21:18-21:30，跳过 mtd0）
用户要求"刷原来的原厂备份、跳过 mtd0"，把 12-05 纯原厂全片备份写回，彻底清掉 OpenWrt 与 framework 污染。

### 背景/踩坑
- 首次用 `uboot_flash_partition.py` 回读 mtd5 时把 15MB 读到 `0x83000000`，覆盖 U-Boot 运行区 `0x83c00000` → 串口挂死，物理断电才恢复。
- `bdinfo` 实测：`memstart=0x80000000 memsize=0x10000000`（U-Boot 只映射 256MB，0x80000000~0x8FFFFFFF）；stack `0x806fffe0`，U-Boot `0x83c00000`，tftp 加载 `0x83c50000`。
- **安全回读地址定为 `0x84000000`**（远离以上所有区，65MB 也能放下）；新建 `tools/uboot_flash_safe.py` / `tools/uboot_safecrc.py`，改为"等 U-Boot 提示符"而非固定延时，避免长命令提前返回。

### 恢复结果（全部 tftp→erase→write→readback→crc32，逐分区与备份一致）
| 分区 | 名称 | 地址/大小 | 预期 CRC | 结果 |
|---|---|---|---|---|
| mtd1 | env | 0xc0000/0x20000 | 9022da91 | MATCH |
| mtd2 | env2 | 0xe0000/0x20000 | 748bd884 | MATCH |
| mtd3 | cfgfs | 0x100000/0x300000 | c5e60fa7 | MATCH(前一轮) |
| mtd4 | kernel1/k0 | 0x400000/0x400000 | 3e7c6319 | MATCH(前一轮) |
| mtd5 | rootfs1/r0 | 0x800000/0xf00000 | 3491e7a2 | MATCH(本轮补校验) |
| mtd6 | kernel2/k1 | 0x1700000/0x400000 | 60d3a4ac | MATCH |
| mtd7 | rootfs2/r1 | 0x1b00000/0xf00000 | c9b72862 | MATCH |
| mtd8 | framework1 | 0x2a00000/0x800000 | 917f3d06 | MATCH |
| mtd9 | framework2 | 0x3200000/0x800000 | 917f3d06 | MATCH |
| mtd10 | apps | 0x3a00000/0x4100000 | 95adf71a | MATCH |

- mtd0（boot，768K）按要求跳过，不动 bootloader。
- 原厂 env 确认：MAC `00:E0:4C:86:70:01` 与当前一致；`bootcmd=if itest.s ${sw_tryactive}==2 then boot_by_commit else boot_by_tryactive`，`sw_active=1 sw_commit=1` → 复位后走 `b1` 从 k1/r1 启动；`ipaddr=192.168.1.3 serverip=192.168.1.7`（故 env 最后刷）。
- 两个槽现均为原厂镜像内容，复位后进原厂系统（内核 3.18.24 luna SDK，版本 V3.00.925R100x）。
- 待用户物理断电复位后验证原厂系统启动。

## 当前卡点与待决策
- 免拆刷入的写操作（mtd 擦写/切槽）尚未执行——涉及覆盖 flash，不可逆
- 新线索：`MIB_TELNET_CLI_*`（telecomadmin / TeleCom_<MAC后6位>）+ `PROVINCE_TELNETCLI_ENABLE` 开关，很可能是完整 CLI shell 入口，但在本机污染环境下无法稳定验证
- 端口 shell（admin/1234）可完整刷机，但那是 TTL，不符合"免拆"要求
- 若要在"干净原厂机"上验证免拆刷入，需要一台未被刷过 OpenWrt、framework 未被污染的机器

## 关键结论（可直接写进教程）
1. 原厂双槽：槽0=k0/r0(原厂 R1002)，槽1=k1/r1；U-Boot `run b0`/`run b1` 手动切，`bootcmd=run b1;run b0`
2. 串口账号 admin/1234 = 完整 root shell；telnet 账号 admin/TeleCom_1234 = 受限诊断 shell
3. telnet 默认被 telnet_account 链 DROP，开法：`iptables -F telnet_account` 或隐藏页 formTelnetEnable
4. 免拆刷机在本机受限于 telnet 受限 shell，需要进一步绕过（Web 加密表单 / framework 清理 / 其它入口）
