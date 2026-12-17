# lephone 一键切换 App（智能手机 ⇄ HomeAssistant 多模蓝牙网关）

把测试机 `lephone V5`（Android 6.0，序列号 `VOI7JFCMIVSWWGAM`）变成一台**可被 HomeAssistant 使用的多模蓝牙网关**，并提供一个 **一键切换 App**：在「智能手机模式」和「多模网关模式」之间切换。

## 核心设计：切换绝不碰 WiFi

这是本项目反复强调的硬性约束。此前在测试双频 WiFi 时，运行时反复操作 wpa_supplicant 曾触发 RTL8192CD 驱动死锁（RCU stall + MAC/PHY 反复初始化），导致光猫 `10.0.0.2` 死机，只能靠看门狗重启恢复。

因此本 App 的切换逻辑**不含任何 WiFi 操作**：

- 不调用 `svc wifi disable/enable`
- 不 kill / 重启 `wpa_supplicant`
- 不改 `/data/misc/wifi/wpa_supplicant.conf`
- 不引入 `WifiManager` 依赖

切换动作只是启动/停止一个前台 BLE 扫描服务（开关蓝牙、启停 BLE scan），光猫 `kzs` / `kzs-5g` 的 WiFi 关联保持原样。已通过源码静态检查（`grep` 无任何 WiFi 操作调用）与实机验证（切换前后 `wifi_on` 值不变）。

## 功能

| 模式 | 行为 |
| --- | --- |
| 智能手机模式（默认） | 普通手机，BLE 扫描关闭，WiFi 保持原状 |
| 多模网关模式 | 前台服务持续 BLE 扫描，收集周边蓝牙广播（Beacon / 传感器），周期上报 HomeAssistant |

- 首页一个大按钮「一键切换」，另可配置 HomeAssistant 地址与长期访问令牌。
- 开机自启：仅当上次处于「多模网关模式」时恢复扫描服务。
- 上报实体：HomeAssistant 中生成 `sensor.lephone_bt_gateway`，`state` 为观察到的 BLE 设备数，`attributes.devices` 为 `MAC|名称|RSSI` 列表。
- 前台通知常驻显示扫描状态与上报结果。

## 安装

```bash
adb -s VOI7JFCMIVSWWGAM install -r firmware/app/hagateway-v1.0.apk
```

MD5：`c96e86923b66cd3531cead1d6faff1ef`（仓库内置版）

> USB 隧道版（内置本机 HA 地址、上报移至后台线程、修复 `NetworkOnMainThreadException`）在部署机本地构建，**令牌不入库**：
> `HA_TOKEN='<长期令牌>' bash source/app/hagateway/build.sh`，`build.sh` 通过 `BuildConfig.HA_TOKEN` 注入令牌。

首次切到「多模网关模式」时，Android 6 会要求**定位权限**（BLE 扫描必需），授予即可。在 App 内「HomeAssistant 设置」填入地址（如 `http://10.0.0.254:8123`）与长期访问令牌。

## 源码与构建

源码在 `source/app/hagateway/`，无需完整 Android SDK，用最小工具链构建：

- JDK（`javac` / `jarsigner` / `keytool`）
- `tools/android-sdk/` 下的 `android.jar`（Robolectric android-all，API 23）、`r8.jar`（d8）、`aapt2.jar`

```bash
cd source/app/hagateway
bash build.sh
# 产出 build/hagateway-v1.0.apk
```

`build.sh` 会保留 `.hagateway-debug.jks` 签名密钥，保证覆盖升级（`install -r`）签名一致。

## 实机验证（已通过）

- APK 安装成功，Activity 正常显示（无 FATAL / AndroidRuntime 崩溃）。
- 启动网关服务：前台通知 posted，`BluetoothLeScanner` 注册成功（`onClientRegistered status=0`），`HAGateway: BLE scan started`，系统 `BtGatt.ScanManager` 已配置过滤。
- BLE 扫描发现真实设备：`E4:01:3D:BF:85:C4`(-87)、`60:89:68:D1:79:DA`(-90)、随机 MAC `DF:3F:5D:67:0F:0C`(-91)。
- 停止服务：`HAGateway: gateway stopped (WiFi untouched)`。
- 全程 `wifi_on` 保持 0（测试时 WiFi 本就关闭），App 未改动 WiFi 状态。

## HomeAssistant 侧配合

在 HA 中取得长期访问令牌（设置 → 个人资料 → 长期访问令牌），填入 App。App 通过 REST API `POST /api/states/sensor.lephone_bt_gateway` 写入实体。可用该实体的设备数触发自动化，或进一步在 HA 侧做 BLE 广播解析（iBeacon / 米家 / Ruuvi 等）。

> 说明：本 App 定位是「多模蓝牙网关」——即把 lephone 的 BLE 扫描能力接入 HA。Zigbee / Z-Wave 等多模需额外硬件，本机仅有 BLE + WiFi，故未包含。

## 实机部署：USB 接入 HA 虚拟机（fnOS / KVM）

本场景下 lephone 通过 USB 插在 fnOS 宿主机（`10.0.0.131`）上，HA 是该机上的 KVM 虚拟机（`10.0.0.178:8123`）。为**完全不碰光猫 `kzs`/`kzs-5g` 的 WiFi**（历史驱动死锁根因），网关数据走 USB，不走 WiFi：

```
lephone App --POST http://127.0.0.1:18123--> (adb reverse) --> fnOS 127.0.0.1:18123
     --> relay.py 转发 --> HA 10.0.0.178:8123/api/states/sensor.lephone_bt_gateway
```

宿主机常驻两个 systemd 服务（部署脚本见 `source/app/hagateway/deploy/`）：

| 服务 | 作用 |
| --- | --- |
| `kzs-ha-relay.service` | `relay.py` 监听 `127.0.0.1:18123`，转发到 `10.0.0.178:8123` |
| `kzs-usb-tunnel.service` | 看护 `adb reverse tcp:18123 tcp:18123`，手机重启/adb 重连后自动重建 |

- 手机的 HA 地址默认值为 USB 隧道地址（`Prefs.DEFAULT_HA_HOST`）；长期令牌由部署机本地构建时经 `HA_TOKEN` 注入（仓库源码中 `BuildConfig.HA_TOKEN` 为空），无需在锁屏的手机上手动输入。
- 上报放在**后台线程**（修复 Android 6 的 `NetworkOnMainThreadException`），每 30s 上报一次。
- **无需 USB 硬件直通给 KVM**：数据经宿主机中继即可，VM 网络连到中继端口；也让手机保持 adb 授权状态。
- 验收：`HAGateway: HA report code=200 devices=N`，HA 中 `sensor.lephone_bt_gateway` 的 `state` 持续增长（实测 8→11→14→15），`friendly_name=lephone 多模网关`，`attributes.devices` 为真实 BLE 广播。
- 全程手机 `wifi_on=0`（WiFi 关闭），光猫双频 AP 配置零改动。

> 免 sudo 的 adb：宿主机需以 root 身份运行 adb（`adb key` 放在 `/root/.android/`），并已将本机 adb 公钥授权到手机。手机重启后 adb 会重新授权一次（同一密钥，无需再点确认）。
