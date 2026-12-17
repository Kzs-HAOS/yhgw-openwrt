# AdGuard Home 部署说明（真机 overlay 增量安装）

本说明记录在本机（中国电信定制版 PT925G / RTL9607C，静态 IP `10.0.0.2`）上以 overlay 增量方式安装 AdGuard Home 的结果。它**不在刷机镜像内**，是刷机完成后额外安装到 ext4 overlay 的，重启保留、恢复出厂/重刷会丢失，可按本文件或脚本重装。

## 版本与兼容性

- AdGuard Home **v1.0.2**，官方 `AdGuardHome_linux_mips_softfloat.tar.gz`（大端 MIPS 软浮点）。
- 已在本机 `MIPS interAptiv mips32r2` 上验证可运行（`--version` 返回 v1.0.2）。
- 二进制大小 38,666,431 字节；实际物理内存占用约 50 MB，设备总内存 246 MB，运行稳定。

## 安装位置（均在 ext4 overlay，持久）

| 路径 | 内容 |
| --- | --- |
| `/opt/AdGuardHome/AdGuardHome` | 主程序 |
| `/opt/AdGuardHome/AdGuardHome.yaml` | 配置（账号、DNS、过滤） |
| `/opt/AdGuardHome/data/` | 过滤规则缓存、统计、会话 |
| `/opt/AdGuardHome/agh.log` | 运行日志 |
| `/etc/init.d/adguardhome` | 开机自启脚本（`S95adguardhome`） |

## 访问与管理

- 管理页：`http://10.0.0.2:3000/`
- 用户名：`admin`
- 密码：`Km070919`
- DNS 服务：`10.0.0.2:53`（TCP/UDP，监听 `0.0.0.0`）

## DNS 配置

- 上游 DNS：阿里 `223.5.5.5`、腾讯 `119.29.29.29`（国内节点，避免 Cloudflare 被污染；load_balance 模式）。
- 关闭 DNSSEC（减少国内解析失败），开启缓存。
- 过滤列表：`AdGuard DNS filter`（官方核心列表，约 20.4 万条规则，误杀率低、自动更新）。
- 已验证：`doubleclick.net`、`google-analytics.com` 解析为 `0.0.0.0`；`www.baidu.com`、`www.qq.com` 正常解析。

## 如何让设备用上过滤

本机是旁路由角色（网关 `10.0.0.1`、DHCP 由上游提供），AdGuard Home 不会自动劫持全网 DNS。按需选择：

1. **单设备**：在该设备 DNS 设置里填 `10.0.0.2`。
2. **整网**：在上级路由（网关 `10.0.0.1`）把 DHCP 下发的 DNS 改为 `10.0.0.2`。这是全网点启用过滤的推荐做法，且无需改动本机网络拓扑。
3. 本机自身当前 DNS 仍指向网关 `10.0.0.1`（`/tmp/resolv.conf` 为网络脚本生成的软链，未改动，避免被覆盖）。

## 运维命令（本机串口/SSH）

```sh
/etc/init.d/adguardhome start     # 启动
/etc/init.d/adguardhome stop      # 停止
/etc/init.d/adguardhome restart   # 重启
/etc/init.d/adguardhome status    # 状态（running / not running）
tail -f /opt/AdGuardHome/agh.log  # 日志
```

## 重装方法

1. 在 PC 下载 `AdGuardHome_linux_mips_softfloat.tar.gz`，取出 `AdGuardHome` 二进制，放到 PC 的 HTTP 目录；
2. 设备 `wget -O /opt/AdGuardHome/AdGuardHome http://<PC_IP>:8088/AdGuardHome` 并 `chmod +x`；
3. 首次启动走安装向导或 `POST /control/install/configure`（字段：扁平 `username`/`password` + 嵌套 `web`、`dns`）；
4. 登录后配置上游 DNS、过滤列表，安装 `/etc/init.d/adguardhome` 并 `enable`。

注意：升级二进制前加 `--no-check-update` 启动，避免程序自动更新把 mips 二进制换成不兼容版本。
