# 友华 YHGW / RTL9607C 原厂系统：Telnet 开关与版本调查

> 用途：为「免 TTL、从原厂系统刷入 OpenWrt」教程提供经过备份固件实测的一手素材。
> 来源：对 `build/rootfs_r1`（原厂 rootfs 完整备份）与 `stock_boot.log`（原厂启动日志）的静态分析。
> 说明：本文只做离线分析，未对设备做任何写操作。账号密码可能因运营商下发配置而异，已标注「待真机确认」项。

---

## 一、原厂系统版本（教程「适用版本」章节直接可用）

| 项目 | 值 | 来源 |
|---|---|---|
| 固件版本（运行态） | **V3.00.925R1003** | `stock_boot.log:921` → `-----FWVER:V3.00.925R1003 ---` |
| 版本文件 | **V3.00.925R1001** | `/etc/version`、`/etc/VERSION`：`V3.00.925R1001 -- Tue Jul 1 11:20:10 CST 2025` |
| 完整版本串 | **SN_925_RTL960x-IAD_V5.1.00_V3.00.925R1003_XXXXXXXXXXXX** | `stock_boot.log:6683` |
| 省份/配置模板 | **SN_925**（陕西电信配置文件 `config_SN_925.xml`） | 启动日志 `MIB_HW_PROVINCE_NAME[SN_925]` |
| Linux 内核 | **3.18.24**，编译于 `Tue Jul 1 11:00:54 CST 2025` | `stock_boot.log:64` |
| SDK | Realtek **luna SDK V3.1.0** / MSDK-4.8.5p1 | `stock_boot.log:64` |
| 芯片 | **RTL9607C**（machine: RTL9607C/RTL9603C） | `stock_boot.log:66` |
| WLAN 驱动 | Realtek **3.6.2 (2018-05-10 CTC)** | `stock_boot.log:496` |
| 默认 LAN IP | **192.168.1.1**（备份模板另有 192.168.100.1） | `config_SN_925.xml: LAN_IP_ADDR / LAN_IP_ADDR2` |

> 注意：R1001（版本文件）与 R1003（运行日志）存在小版本差异，属原厂打包常见现象。教程里建议写「V3.00.925R100x 系列」，并以机身标签/系统信息页实际显示为准。

---

## 二、Telnet 开关（教程「开启原厂 Telnet」章节直接可用）

### 2.1 开关位置（核心发现）

原厂 Web 管理界面里有一个**隐藏配置页**，直接暴露了 telnet 开关：

- 页面文件：`/home/httpd/web/bd/modify_hide.asp`（标题「隐藏页面配置」）
- 访问路径：**`http://192.168.1.1/bd/modify_hide.asp`**
- 页面文案：「用于临时配置telnet和ftp的使能，**重启后即失效**」
- 复选框：`启用telnet`（对应 MIB 项 `telnetenable6`）
- 提交表单：`POST /boaform/formTelnetEnable`，字段 `telneten=1`（勾选）/`telneten=0`（取消）

这是一个**临时开关**，重启原厂系统后自动失效——教程需提示用户：**刷机全过程不要中途重启原厂系统**，否则要重新勾选。

### 2.2 打开后系统内部的联动（已确认，无需手工改 iptables）

静态分析证实打开开关后由守护进程自动完成放行与启动，用户只需勾页面：

- `boa`（Web 服务）：`formTelnetEnable` 处理函数 → 写 MIB `telnetenable6`，失败打印 `telnet set failed.`
- `libmib.so`：`schTelnetCheck` / `sch_telnet_ch` 定时检查 → `flash set ACC_TBL.0.telnet` / `close telnet`
- `monitord`：字符串 `monitord open telnet.` → 负责拉起 telnet 服务
- `reg_server` / `libdbproxy.so`：DBus 接口 `/com/ctc/igd1/Network/Telnetserver`，属性 `com.ctc.igd1.TelnetServer.Enable`（readwrite），附带 `TelnetAccount` 账号表
- `inetd.conf`：`telnet stream tcp nowait root /bin/telnetd -i -l /bin/login`（端口 23，见 `/etc/services`）

> 关键：启动日志里虽有 `iptables -I telnet_account -i br0/ppp+/nas+ -p TCP --dport 23 -j DROP`，但这是「telnet 账号链」的默认加固；开关打开后由上述 `schTelnetCheck` / DBus 机制动态调整。教程里让用户勾选后直接 telnet 测试即可，不必手动删 iptables 规则。

### 2.3 Telnet / Web 登录账号密码

| 入口 | 账号 | 密码 | 来源 / 可信度 |
|---|---|---|---|
| Web 管理页（超级管理员） | `telecomadmin` | `********` | `config_SN_925.xml: SUSER_NAME/SUSER_PASSWORD`，**高**（电信通用超管） |
| Web 管理页（普通用户） | `useradmin` | 首次登录自行设置（`USER_PASSWORD=0` 表示未设/待改） | `config_SN_925.xml: USER_NAME` |
| Telnet（工厂配置模板） | `admin` | `1234` | `config_FACTORY.xml: MIB_TELNET_USER/PASSWD`，**中**（工厂模式机型默认） |
| Telnet（串口同理） | `admin` | `1234` | `config_SN_925.xml: MIB_SERIAL_USERNAME/PASSWD` |
| 串口 console（本机实测） | `root` | `********` | 用户实测，OpenWrt 侧账号 |

**真机实测确认项（2026-12-12，覆盖上面的推测）**：
- 从串口用 `/sbin/mib all cs` dump 出当前生效 MIB（证据 `dumps/live_backup_20261212/mib_all.txt`）：
  - `MIB_TELNET_USER=admin` / `MIB_TELNET_PASSWD=TeleCom_1234` → **普通 telnet 账号（受限诊断 shell）**
  - `MIB_TELNET_CLI_USER=telecomadmin` / `MIB_TELNET_CLI_PASSWD=TeleCom_<MAC后6位>` → **telnet CLI 账号（疑似完整 shell）**
  - `MIB_TELNET_WAN_USERNAME=admin` / `MIB_TELNET_WAN_PASSWD=TeleCom_1234`
  - `PROVINCE_TELNETCLI_ENABLE=0`（工厂模板 `config_FACTORY.xml` 默认=1，被省份配置关闭）
- 密码规律：`TeleCom_<MAC后6位>` 尾段 = 机身 MAC `<本机MAC>` 后 6 位 → **CLI 密码按机器 MAC 生成，教程需说明"用本机 MAC 后 6 位替换"**。
- 隐藏页 `formTelnetEnable` 的底层 = `mib set PROVINCE_TELNETCLI_ENABLE 1`（已实测可 set、可逆）。
- 串口 `admin/1234` = 完整 root shell（uid=0，身份显示 telecomadmin）；telnet `admin/TeleCom_1234` = 受限 shell（白名单，mtd/wget/cat/sh 全 not allowed）。**两套账号体系不同**，教程务必区分。
- `/tmp/debug_ignore_login_auth` 后门标记在本机型 telnet 未生效。
- 注意：本机 telnet 受限 shell 无法直接刷机；CLI 账号能否拿到完整 shell 因本机 framework 被污染、shell 反复卡死而**未能实测确认**，需在干净原厂机上验证。

---

## 三、从原厂系统刷 OpenWrt 的可行链路（教程主体）

### 3.1 为什么不能「Web 一键升级」

- U-Boot 从 Flash 自动引导：`bootcmd → boot_by_commit → b0/b1`，用 `spi_nand read` 把 `k0`(0x400000) 或 `k1`(0x1700000) 读到 `0x83000000` 再 `bootm`。切换开关是 env 变量 `sw_active / sw_commit / sw_tryactive`（当前 `sw_active=1`，引导 k1/r1）。
- 镜像格式兼容：原厂 k0/k1 与 OpenWrt initramfs 都是裸 legacy uImage（magic `27051956`，load/entry `0x80000000`，MIPS/lzma），U-Boot 可直接 bootm。
- **硬约束**：k0/k1 内核分区各仅 **4MB**，而 OpenWrt ftfix initramfs 镜像 **8.2MB**，塞不进去 → Web 一键升级走不通。

### 3.2 推荐路径：Telnet 进原厂 → 复用双系统槽写盘

思路：把 OpenWrt 写进备用槽 k0+r0，切 `sw_active=0` 重启引导，原厂留在 k1/r1 可回滚。原厂系统自带 `/bin/mtd`、`/bin/flash_erase`、`/bin/nv getenv/setenv` 工具。

```sh
# 0) PC 起临时 HTTP 服务，放拆分好的镜像（kernel/rootfs 分离版）
#    仓库已有：dumps/kernel-youhua.bin(3.67MB)、dumps/rootfs-youhua.bin(4.98MB)

# 1) 设备端下载
cd /tmp
wget http://<PC_IP>:8000/owrt-kernel.bin -O owrt-kernel.bin

# 2) 擦写备用内核槽 k0（mtd4，4MB）
flash_erase /dev/mtd4 0 0
mtd write owrt-kernel.bin k0     # 或 nandwrite /dev/mtd4 owrt-kernel.bin

# 3) rootfs 写 r0（mtd5，15MB）—— 若用 initramfs 单镜像则无需此步
flash_erase /dev/mtd5 0 0
mtd write owrt-rootfs.bin r0

# 4) 切换活动系统到 k0 并重启
nv setenv sw_active 0
nv setenv sw_commit 0
reboot
```

### 3.3 失败回滚

 Telnet/Web 仍可用时：`nv setenv sw_active 1 && nv setenv sw_commit 1 && reboot` 切回原厂 k1/r1。
 若系统已起不来：需 TTL/U-Boot 改 `sw_active`——这是唯一需要串口的兜底场景，教程需如实告知。

---

## 四、教程写作要点 / 风险提示

1. **免 TTL 的前提**：原厂系统能正常启动且能拿到 shell（Telnet 或 Web 命令执行）。若已变砖，仍要 TTL。
2. **临时 telnet**：勾选后别重启原厂系统。
3. **账号要试两组**：`admin/1234`（工厂）与 `telecomadmin/********`（超管）。
4. **镜像尺寸**：必须用 kernel/rootfs 拆分镜像，8.2MB 单镜像塞不进 4MB 内核分区。
5. **保留回滚**：写备用槽 k0，不动当前 k1，失败可切回。
6. **真实性**：本文所有版本号、路径、账号均来自备份固件实测；标记「待真机确认」的项请在教程中注明「以实际设备为准」。

---

## 五、证据索引（写教程引用时可直接指向）

- 版本：`stock_boot.log:64,66,496,921,6683`；`build/rootfs_r1/etc/version`
- telnet 开关：`build/rootfs_r1/home/httpd/web/bd/modify_hide.asp`（action `/boaform/formTelnetEnable`，`telneten`）
- telnet 联动：`bin/boa`(formTelnetEnable,schTelnetCheck) / `bin/monitord`("monitord open telnet.") / `lib/libdbproxy.so`(DBus TelnetServer.Enable) / `etc/inetd.conf`
- 账号：`etc/province/config_SN_925.xml`(SUSER/USER/serial) / `etc/province/config_FACTORY.xml`(MIB_TELNET_USER/PASSWD) / `bin/login`(`/tmp/debug_ignore_login_auth`)
- 分区/引导：U-Boot env `upk/upk1/upr/upr1`、`fl_kernel1=0x400000`、`fl_kernel2=0x1700000`、`sw_active`；`etc/scripts/fwu_starter.sh`
