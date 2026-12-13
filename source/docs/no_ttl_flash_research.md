# 免 TTL 从原厂系统刷入 OpenWrt：工具链与可行路径实证（2026-12-12）

> 目标：把机器刷回纯原厂后，验证"不接 TTL 串口、纯靠原厂系统 + 网络"刷入 OpenWrt 的路径。
> 所有结论来自对 `dumps/flash_backup/`（12-05 纯原厂全片备份解包出的 `build/rootfs_r1`）的静态实证，非猜测。

## 一、原厂刷机工具链实测（决定方案的关键）

对 `build/rootfs_r1/bin/` 逐个核实：

| 工具 | 存在 | 能力（从二进制 usage 字符串提取） |
|---|---|---|
| `nv` | ✅ | `nv getenv <名>` / `nv setenv <名> <值>` —— **可读写 U-Boot env**（`fw_env` 设备 `/dev/mtd`），这是免拆切槽的核心 |
| `flash_erase` | ✅ | `flash_erase <mtddev> 0 0` 擦除整块 MTD |
| `flash_eraseall` | ✅ | 壳脚本，转发到 `flash_erase <dev> 0 0` |
| `mtd` | ✅ 但**精简版** | 只有 `mtd show` 和 `mtd writeOn [1\|0] <dev>` —— **没有 write 命令！** |
| `wget` | ✅ | 独立二进制（非 busybox），可从 PC 下载镜像 |
| `nandwrite` | ❌ | **不存在**（busybox 里也没有该 applet） |
| `dd` | ❌ | **实测系统里没有 dd**（busybox 1.22.1 未编入该 applet）。写入改用 `cat 镜像 > /dev/mtdblockN` |
| `mib` | ✅ | 读写 MIB（`mib set/get`，dump 用 `mib all cs`） |

**两个必须纠正的错误认知**（旧文档/旧 FLASH_GUIDE 写错）：
1. 旧文档写 `mtd write owrt-kernel.bin k0` —— **行不通**，原厂 `mtd` 只有 show/writeOn，没有 write。
2. 旧 FLASH_GUIDE 方法二写 `nandwrite -p /dev/mtd6 ...` —— **行不通**，原厂系统里根本没有 nandwrite。
   → 正确写法是 `flash_erase /dev/mtdN 0 0` + `cat 镜像 > /dev/mtdblockN`（dd 也不存在，实测）。

## 二、切槽机制（确认可行）

- `nv setenv sw_active <0|1>` / `nv setenv sw_commit <0|1>` 可改 U-Boot env，字符串证据：`sw_active`、`sw_active=%d`、`fw_env`。
- U-Boot env 关键项（原厂备份 `fb_mtd1/2.bin` 实测）：
  - `fl_kernel1=400000`（k0）、`fl_kernel2=1700000`（k1）
  - `boot_by_commit`：`sw_commit==0 → b0（k0/r0）`，`sw_commit==1 → b1（k1/r1）`
  - 当前 `sw_active=1 sw_commit=1` → 原厂跑 **k1/r1**；备用槽 **k0/r0**（mtd4/mtd5）。
- 免拆刷入策略：**把 OpenWrt 写进备用槽 k0/r0，再 `nv setenv sw_active 0; nv setenv sw_commit 0; reboot`**，失败可切回 k1/r1 原厂。

## 三、官方固件升级通道（另一条免拆路径）

从原厂二进制提取出的完整升级链：

```
Web 上传 /boaform/admin/formUpgradePop
  → boa 存文件到 /var/tmp2/rtktmpXXXXXX
  → libmib.so: fwupgrade_pushweb_set  (校验: /bin/tar tf <file> md5.txt > /dev/null)
  → configd: /etc/scripts/fwu_starter.sh <槽0/1> /tmp2/imgXXXXXX
  → fwu_starter.sh: tar -xf 解出 fwu.sh + md5.txt → md5sum 校验 fwu.sh → sh fwu.sh <槽> <img>
```

**校验极弱**（`docs/.../fwu_starter.sh` 实证）：
- `libmib.so` 只检查 tar 里"存在 md5.txt"。
- `fwu_starter.sh` 只校验 `fwu.sh` 的 md5 与 md5.txt 一致（可自算自签）。
- → 理论上可构造自定义升级包：tar 内含自写的 `fwu.sh`（用 `flash_erase`+`dd` 把 OpenWrt 写进槽）+ 匹配的 md5.txt，通过 Web 升级页上传即可免拆刷入。

风险： plague `cfg_check_image2` / configd 里还有 checksum 校验字符串（`Checksum failed(msgparser cfg_check_image2)`），可能存在额外镜像头校验，需真机试错确认；此路径优雅但不确定性高于 telnet+dd。

## 四、推荐免拆方案（telnet → wget → dd → nv）

前提：拿到原厂系统完整 shell。三条入口按可行性排序：
1. **TTL 串口 admin/1234**：完整 root shell（uid=0）——但这需要 TTL，不算免拆。
2. **telnet CLI 账号**：`telecomadmin` / `TeleCom_<MAC后6位>`（密码尾段 = 本机 MAC 后 6 位，逐台不同），由 `PROVINCE_TELNETCLI_ENABLE` 控制。
3. 隐藏页 `formTelnetEnable` 开普通 telnet → 普通账号 `admin/TeleCom_1234`。
   > **实测修正（见第七节）**："普通账号是受限 shell"是在 framework 被污染的旧环境测得的错误结论。刷回纯原厂 + 擦除重建 cfgfs 后，**`admin/TeleCom_1234` 拿到的就是 uid=0 的完整 root shell**，这才是免拆刷入的正解。

拿到完整 shell 后的操作（写备用槽 k0/r0）：

```sh
cd /tmp
# PC 起 HTTP 服务放 build/out/full-flash/kernel.bin 和 root.bin
wget http://<PC_IP>:8000/kernel.bin -O kernel.bin
wget http://<PC_IP>:8000/root.bin   -O root.bin

# 确认 mtd 号：cat /proc/mtd （k0=mtd4, r0=mtd5）
flash_erase /dev/mtd4 0 0
cat kernel.bin > /dev/mtdblock4
flash_erase /dev/mtd5 0 0
cat root.bin   > /dev/mtdblock5

# 切到 k0/r0 并重启
nv setenv sw_active 0
nv setenv sw_commit 0
reboot
```

回滚：`nv setenv sw_active 1; nv setenv sw_commit 1; reboot` 切回原厂 k1/r1（前提原厂槽未被破坏）。

## 五、下一步真机验证清单（机器刷回纯原厂后）

1. 物理断电重启 → 确认进原厂系统（内核 3.18.24 luna SDK，br0=10.0.0.29）。
2. Web 隐藏页 `http://10.0.0.29/bd/modify_hide.asp` 勾"启用 telnet" → `PROVINCE_TELNETCLI_ENABLE=1`。
3. telnet 10.0.0.29（或设备当前 IP），用 `telecomadmin` / `TeleCom_<本机MAC后6位>` 登录 → **验证是否完整 shell**：执行 `id` 应 uid=0，试 `cat /proc/mtd`。
4. 若完整 shell → 走第四节路径刷备用槽 k0/r0，切槽重启验证 OpenWrt。
5. 若受限 shell → 走第三节自定义升级包路径（Web 上传 tar）。
6. 全程保留 k1/r1 原厂槽作为回滚兜底。

## 六、证据索引
- 工具链：`build/rootfs_r1/bin/{nv,flash_erase,mtd,wget}`、`bin/busybox`（**实测无 dd/nandwrite**；写入用 `cat 镜像 > /dev/mtdblockN`）
- 升级链：`build/rootfs_r1/bin/configd`（`fwupgrade_pushweb_set`、`/etc/scripts/fwu_starter.sh %s %s`、`/tmp2/imgXXXXXX`）、`lib/libmib.so`（`/bin/tar tf %s md5.txt`）、`etc/scripts/fwu_starter.sh`
- 切槽/U-Boot env：`dumps/flash_backup/fb_mtd1.bin`/`fb_mtd2.bin`、`docs/stock_telnet_and_version_research.md`
- 账号：`dumps/live_backup_20261212/mib_all.txt`

---

## 七、真机实战：免 TTL 刷入成功（2026-12-12）

**结论：全程未接 TTL，纯靠网络 telnet + wget + flash_erase + cat + nv，成功把 OpenWrt 刷入备用槽 k0/r0 并引导启动。**

### 7.1 前置：把机器刷回纯原厂（此阶段用 TTL 准备环境）
- 用 12-05 纯原厂全片备份把 mtd1~mtd10 全部经 U-Boot 物理地址直刷恢复（跳过 mtd0），CRC 全部一致。
- 踩坑：mtd3(config) 是 **yaffs2**，U-Boot 裸写只写数据区、不写 OOB tags → 内核挂载 yaffs 时 `ECC ERROR ECDEAD0F` 循环重启。
- 修复：U-Boot 里 `spi_nand erase 0x100000 0x300000` 擦掉 cfgfs，原厂系统启动后用默认配置自动重建 yaffs2（`cfgfs_ok` / Format），成功进原厂 shell。
- 此阶段串口 `admin/1234` 登录拿到 `uid=0(telecomadmin)` 完整 root shell，内核 3.18.24 luna SDK V3.1.0，版本 V3.00.925R1001。

### 7.2 免拆关键闸门：telnet root shell（决定性发现）
- 擦除 cfgfs 重建默认配置后，`telnet_account` iptables 链变为 **ACCEPT**（不再是污染环境的 DROP）。
- 原厂 br0 恢复出厂默认 `192.168.1.1`（不再是运营商 10.0.0.29）。
- 从串口给 br0 加临时同段 IP `10.0.0.250`（`ifconfig br0:0 10.0.0.250 netmask 255.255.255.0 up`），使 PC(10.0.0.231) 可达。
- **telnet 10.0.0.250，账号 admin / 密码 TeleCom_1234 → uid=0(telecomadmin) 完整 root shell！**
  - 默认配置：`MIB_TELNET_CLI_USER=telecomadmin`、`MIB_TELNET_CLI_PASSWD=TeleCom_1234`、`PROVINCE_TELNETCLI_ENABLE=1`。
  - 之前"普通 telnet 是受限 shell"的结论是在 framework 被污染的旧环境测的，作废。
- 踩坑：telnetd 有按来源 IP 的错密锁定，锁文件形如 `/var/telnetd.lock.::ffff:10.0.0.231`，用 `rm -f /var/telnetd.lock.*` 解锁。**只用正确账号一次登录，不要试错密码。**

### 7.3 镜像传输（免 TTL）
- PC 起 `python -m http.server 8000`（镜像目录 build/out/full-flash/）。
- 机器侧 telnet：`wget http://10.0.0.231:8000/kernel.bin -O /tmp/ow-kernel.bin`（实测 13.38 MB/s）、root.bin 同理，MD5 与本地一致。

### 7.4 写入备用槽（免 TTL，核心）
- 实测工具链：**无 dd、无 nandwrite、原厂 mtd 只有 show/writeOn（无 write）**。
- `mtd show` 关键：mtd04/mtd05(k0/r0) writeOn=1（可写），mtd06/mtd07(k1/r1 当前运行槽) writeOn=0（写保护）——系统保护运行槽，备用槽正好用来刷。
- 写入方式（内核 MTD 层自动处理 ECC，与 U-Boot 裸写不同）：

```sh
flash_erase /dev/mtd4 0 0
cat /tmp/ow-kernel.bin > /dev/mtdblock4
flash_erase /dev/mtd5 0 0
cat /tmp/ow-root.bin   > /dev/mtdblock5
```

- 校验方法：md5sum 整个 mtdblock 会不一致（设备 4MB vs 镜像 3.67MB，尾部 0xFF 填充）。正确用 `cmp /tmp/ow-kernel.bin /dev/mtdblock4`，报 `EOF on ow-kernel.bin` = 前 N 字节完全一致 = 成功；root.bin 同理（5349376 字节一致）。

### 7.5 切槽与验证（免 TTL）
- `nv setenv sw_active 0; nv setenv sw_commit 0`（sw_tryactive=2 保持），U-Boot boot_by_commit → b0 → k0/r0。
- telnet 执行 reboot（全程未碰串口）。
- 串口仅用于观察验证：`Booting kernel from Legacy Image at 83000000` → Linux version/OpenWrt（内核 6.18.55，backports v7.2）→ wlan0/wlan1 起来 → 无 panic/Oops。
- `/etc/os-release` = OpenWrt SNAPSHOT；`uname -a` = 6.18.55 mips。

### 7.6 已知遗留（非刷入问题，属镜像/平台特性）
- **overlay 落在 tmpfs**：`mount_root: no usable overlay filesystem found, using tmpfs overlay`。根因是 OpenWrt 6.18 内核对这块 SPI-NAND 读 OOB 报 error -77，rootfs_data(0x2100000) jffs2 挂载失败。擦除 mtd8 重建后仍如此 → 驱动层限制，非刷入过程引入。影响：配置不持久化（重启丢失），系统功能正常。
- **LAN IP=192.168.1.1**（干净镜像默认），非原运营商段；已用 `ifconfig switch:0 10.0.0.250/24` 临时同段访问，LuCI Web(80) 正常；SSH 因干净镜像空密码被 dropbear 拒绝（安全设计，需先设密码）。
- **偶发重启**：长时间压测 uptime 曾连续增长 4 分钟无异常，期间出现过一次 `Reboot failed -- System halted`，判定为偶发（可能与反复 passwd/交互状态有关），非固定周期看门狗复位，需持续观察。
- 回滚兜底：k1/r1 仍是原厂镜像，`nv setenv sw_active 1; nv setenv sw_commit 1; reboot` 即可切回原厂。

### 7.7 可复用账号与地址速查

| 项 | 值 |
|---|---|
| 串口登录（原厂） | admin / 1234（root shell） |
| telnet（原厂重建默认配置后） | admin / TeleCom_1234（root shell） |
| telnet 解锁 | rm -f /var/telnetd.lock.* |
| 原厂 br0 IP | 192.168.1.1（出厂默认） |
| 备用槽 / 运行槽 | k0/r0=mtd4/5（刷 OpenWrt）；k1/r1=mtd6/7（原厂） |
| 免 TTL 写入 | flash_erase /dev/mtdN 0 0 + cat img > /dev/mtdblockN |
| 切槽 | nv setenv sw_active 0/1; nv setenv sw_commit 0/1; reboot |

## 八、后续稳定性修复：FT/跨射频切信道 panic（2026-12-12）

免拆刷入成功后，机器每 ~89 秒必现 `Kernel panic - not syncing: Fatal exception`（`Comm: iw`，调用链 `cfg80211_ft_event → ... → SwChnl → config_phydm_switch_band/channel_8822b`）。

### 排查过程
- 曾误判为驱动 NULL 指针，先后打 V2/V3/V4 补丁重编译 4 轮（`dm->priv` → `dm->mp_mode` → `phydm_ccapar`），每次崩溃点都往下跳一个函数（打地鼠），均未根治。
- 决定性实验：**杀掉 hostapd 后静置 135 秒无 panic** → 触发源锁定为 hostapd（处理 WiFi 客户端漫游时的 FT 事件）。

### 真正根因（一行脚本 bug）
- `/etc/init.d/wifi-kzs`（S99 开机启动，生成 SSID=kzs 的 hostapd）里 **`# ip link set wlan0 up` 被注释掉了**。
- 脚本自身注释已写明："wlan0（8822B）虽不启动 AP，但必须完成一次初始化，否则驱动内部跨射频切信道时会命中未注册的 RF 操作而 panic"——正是当前症状。
- wlan0 未初始化 → wlan1 处理漫游时跨射频切信道 → 命中未注册 RF 操作 → NULL 解引用 panic。

### 修复
- 把 `wifi-kzs` 里的 `# ip link set wlan0 up` 取消注释，重打包进 root 镜像（驱动保持原版，无需重编译）。
- 经 U-Boot 重刷 r0 后验证：静置 230 秒 **0 panic**，uptime 持续 236 秒，hostapd/wlan0/wlan1 全部正常，LuCI Web 可达。
- **正式镜像已更新**：`build/out/full-flash/root.bin`（MD5 b4c5b92c950da357b6ca6788b8e8244d），kernel.bin 不变。
- 教训：这类"跨射频 NULL panic"优先查启动脚本的射频初始化完整性，比逐个改驱动 return 高效得多。

### 编译产物备注
- 期间重编译的 V2/V3/V4 驱动未采用（最终方案不改驱动）；源码 `phydm_hal_api8822b.c` 现存 V2/V3/V4 实验性补丁标记，如需纯净源码可从 `.bak.v2`/`.bak.ftpanic` 恢复。
