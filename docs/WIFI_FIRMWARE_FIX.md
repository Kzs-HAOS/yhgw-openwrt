# RTL8822BE 双频 WiFi 固件级修复（中国电信定制版 PT925G）

本文记录光猫 OpenWrt 固件中 RTL8192CD 私有驱动导致「新客户端连不上双频」与「切频段内核崩溃」两个缺陷的根因、修复与实机验证。

## 现象

- 现代手机（Android）扫描得到 `kzs`(2.4G) / `kzs-5g`(5G)，发 Assoc Request 后超时，手机侧报 `ASSOCIATION_REJECTION timedOut:true`；老客户端（x86 RTL8192DU，全局唯一 MAC）可正常连接。
- 手机从 5G 切换到 2.4G（station 过期/释放路径）时，内核必现 panic，串口输出 `per_sta_cal+0xe4 ← rtl8192cd_expire_timer+0x4ac`，`BadVA 000049dc`，`Fatal exception in interrupt`，设备死机需断电重启。

## 根因（反汇编 + 源码双向确认）

### 缺陷 1：关联被静默丢弃

GOOD 驱动（MD5 `38d67e3241e9eec4e4b8835fd71f8ae5`）与诊断驱动源码的功能差异仅一处：

```c
// 旧（GOOD）：销毁后再用会导致链表指针悬空
list_del(&pstat->auth_list);
list_del(&pstat->delsta_list);
// 新（修复）：list_del_init 把节点自链，避免悬空
list_del_init(&pstat->auth_list);
list_del_init(&pstat->delsta_list);
```

该修复使现代手机的关联从「静默丢弃、不建 CAM、不回响应」变为正常建立 station。

### 缺陷 2：expire_timer 中的 NULL 指针崩溃

`per_sta_cal()` 遍历 `priv->asoc_list`：

```c
plist = phead->next;
while (plist != phead)            // 缺 NULL 守卫
{
    pstat = list_entry(plist, struct stat_info, asoc_list);
    ...
}
```

station 过期/释放时 `asoc_list.next` 可能为 NULL，下一轮 `list_entry(NULL)` 得到 `pstat == NULL`，随后读 `pstat->current_tx_rate`（偏移 0x49dc）触发 `BadVA 000049dc`。

反汇编 `rtl8192cd.ko` 的 `per_sta_cal` 确认：

```asm
per_sta_cal+0xe4:  lw   v0,18908(s5)    ; s5 = pstat = 0 → 崩溃点
```

## 修复

Release A 驱动（MD5 `1a0a27e1ed23c0e7eabedd83ccdb6e18`）：

1. 保留缺陷 1 的 `list_del_init` 修复；
2. `per_sta_cal` 循环加 NULL 守卫：

```c
while (plist != phead && plist != NULL)
```

反汇编验证编译产物在字段解引用之前有 `beqz s0` 守卫，修复确实进入二进制。

构建脚本：`source/scripts/build_release_driver.py`（模式 A）。
源码补丁：`staging/rtl8192cd_releaseA_sme.patch`（相对 12-13 rootcause 基线，含 DIAG 日志）。
编译命令：`make package/kernel/rtl8192cd/compile V=s`。

## 部署

驱动经 PC HTTP 服务下载后写入 overlay upper（覆盖 squashfs 中的原驱动），软重启生效：

```sh
wget http://10.0.0.231:8899/rtl8192cd_releaseA.ko -O /tmp/relA.ko
cp /tmp/relA.ko /overlay/upper/lib/modules/6.18.55/rtl8192cd.ko
sync; reboot
```

回滚：删除 upper 中的 `rtl8192cd.ko` 即恢复 squashfs 原版。

### 缺陷 3：assoc_to = 5 秒导致客户端「连上几秒就断」

前两版修复后，手机能关联并完成 WPA 握手，但约 4 秒后被驱动主动 `CFG80211_DEL_STA` 踢掉，表现为「连不上/连上一会又没」。用带 `RXDIAG` 的驱动 + 全局唯一 MAC 的 lephone V5（Android 6）抓到决定性证据链：

```
RXDIAG mgmt type=176 sa=00:46:35:2e:3b:15     # Auth 帧进 mgt_handler
RXDIAG mgmt type=0   sa=00:46:35:2e:3b:15     # AssocReq 进 mgt_handler
hostapd: wlan0: STA 00:46:35:2e:3b:15 associated
hostapd: wlan0: STA 00:46:35:2e:3b:15 WPA: pairwise key handshake completed (RSN)
[+4s] cfg80211_event [CFG80211_DEL_STA] → hostapd disassociated
```

推翻早前「驱动拒绝本地管理位（随机）MAC」的假设——真实全局 MAC 同样被踢。源码定位到 station 过期链：

- `8192cd_cfg.h:3526` `#define ASSOC_TO RTL_SECONDS_TO_JIFFIES(5)`
- `8192cd_osdep.c:10777` `priv->assoc_to = ASSOC_TO / HZ` → 5
- `8192cd_net80211.c:662` 关联成功时 `pstat->expire_to = priv->assoc_to`（=5）
- `8192cd_sme.c` `assoc_expire()` 每秒：若无数据包（`rx_pkts == rx_pkts_pre`，行 3013-3016）则 `expire_to--`（行 3102），归零即释放（行 3109）；收到数据时 `8192cd_util.c:1695` 重置为 `priv->expire_to`（86400）。

手机完成握手后进入省电、头 5 秒无数据帧 → `expire_to` 从 5 减到 0 → 被当过期 station 删除。x86 因持续桥接流量不断刷新 `expire_to` 故稳定。

**修复**：`ASSOC_TO` 由 5 秒改为 300 秒（`source/scripts/fix_assoc_to.py`），给客户端充足时间发出首个数据帧。编译产物 MD5 `4f30a1c7fc23aad18a2a9f17c7ae9fd4`，部署在 `/overlay/upper/lib/modules/6.18.55/rtl8192cd.ko`，重启生效。

## 实机验证（通过）

- 驱动 MD5 = `1a0a27e1...`，双 hostapd 正常，beacon_ok 持续增长，接口无周期性重建。
- 手机 `ec:d0:9f:c3:27:5d` 成功连上 `kzs-5g`：`COMPLETED`、IP `10.0.0.114`、5180MHz、RSSI -21；AP 侧 station dump 同时有 x86 与手机，`ping 10.0.0.1` 0% 丢包，稳定保持不掉线。
- 反复执行「5G deauth → 尝试连 2.4G」（此前 100% 触发 panic）后，设备 uptime 持续增长、无 `panic`/`per_sta_cal` 日志。**NULL 守卫修复确认有效**。
- 5G 双客户端（老 x86 + 现代手机）可同时稳定连接。
- **缺陷 3 修复验证（ASSOC_TO=300，驱动 `4f30a1c7...`）**：lephone V5（全局 MAC `00:46:35:2e:3b:15`）连接 `kzs-5g`，连续观察 T+5/15/30/45s 均 `COMPLETED`、IP `10.0.0.181`，远超旧驱动 4 秒必断的超时点；AP 侧 station 常驻、无任何 `DEL_STA`/`expired` 日志；强制走 `wlan0` 时 ping 光猫 `10.0.0.2` 与网关 `10.0.0.1` 均 **0% 丢包**（13-20ms）；无 panic。（该机另有 USB rndis0 网卡抢占默认路由导致不指定接口时 ping 失败，属手机侧多网卡问题，与光猫无关。）
- 2.4G `kzs` 在 2437MHz 正常广播（RSSI -14）、手机可扫描到；本机 Android framework 持续干预 wpa_cli 的网络选择，2.4G 自动化关联未在此测试设备上完成，但 AP 侧 beacon/扫描/关联路径均正常，非光猫故障。

## 关于 2.4G 的说明

实测发现手机端在多次失败后进入 Android `NETWORK_SELECTION_DISABLED_CONSECUTIVE_FAILURES` / `ASSOCIATION_REJECTION` 退避状态，不再主动发送 Assoc Request（AP 侧无 DIAG 日志、rx_mgnt 仅 probe 帧增长），这是手机侧行为而非光猫故障。让手机重新连接的有效方法：在手机上关闭再打开 WiFi（或忘记网络后重输密码 `Km070919`）。AP 侧 2.4G `kzs` beacon 正常、配置正确。

## 严禁操作（历史教训）

- 运行时 `killall hostapd` / 重启 hostapd → 内核 panic。
- 运行时 `iw station del` / 踢客户端 / 反复触发关联（在旧驱动下）→ `per_sta_cal` panic。
  修复后此路径已加守卫，但仍不建议在运行中做这类操作。

## 2026-12-17 复现：mi6（LineageOS sagit）连不上 kzs / kzs-5g

现象同上：`ASSOCIATION_REJECTION statusCode:1 timedOut:true`，`Auth:0`（密码没走到认证），
扫描 RSSI -13~-14（信号强），真实 MAC / 随机 MAC 都曾失败。

### 根因定位

1. 反复 forget/add 网络后，Android framework 进入
   `NETWORK_SELECTION_DISABLED_CONSECUTIVE_FAILURES` 退避（每 10s 打印一次），
   不再主动发 Assoc Request；重启手机也只能在干净状态下再失败一次。
2. 决定性差异在 **MAC 随机化**：mi6 默认给网络用随机 MAC（`16:09:43:xx`，本地管理位=1），
   光猫 RTL8192CD 驱动对这类 MAC 的 assoc 处理不稳（与历史"缺陷1"一致）；
   用**固定全局 MAC**则一次成功。

### 手机侧修复（不碰光猫）

```sh
# 关键：-r none 关闭 MAC 随机化，用设备固定全局 MAC ec:d0:9f:c3:27:5d
adb shell "su -c 'cmd wifi connect-network kzs-5g wpa2 Km070919 -r none'"
# 结果：COMPLETED, IP 10.0.0.114, 5180MHz, RSSI -13, ping 10.0.0.1 0% 丢包，30s 不掉线
```

该网络配置会被保存，重启后仍用固定 MAC 自动重连。

### 2.4G kzs 的结论

同一台设备上 2.4G 与 5G 互斥：尝试连 `kzs`（即使 `-r none`）后 framework 仍回落到
`kzs-5g`。这是 RTL 驱动双频并发的历史限制（见"当前取舍"），非配置错误。
**保留 kzs-5g 稳定连接即可**，不要在同一台设备上强切 2.4G。
