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

> **源码已拆分到独立仓库**：[Kzs-HAOS/kzs-mode-switch-app](https://github.com/Kzs-HAOS/kzs-mode-switch-app)，本仓库只保留成品 APK 与本文档。
>
> USB 隧道版（内置本机 HA 地址、上报移至后台线程、修复 `NetworkOnMainThreadException`）在部署机本地构建，**令牌不入库**：
> 克隆新仓库后 `HA_TOKEN='<长期令牌>' bash build.sh`，`build.sh` 通过 `BuildConfig.HA_TOKEN` 注入令牌。

首次切到「多模网关模式」时，Android 6 会要求**定位权限**（BLE 扫描必需），授予即可。在 App 内「HomeAssistant 设置」填入地址（如 `http://10.0.0.254:8123`）与长期访问令牌。

## 源码与构建

源码已独立为仓库 [Kzs-HAOS/kzs-mode-switch-app](https://github.com/Kzs-HAOS/kzs-mode-switch-app)（原 `source/app/hagateway/` 已从本仓库移除）。无需完整 Android SDK，用最小工具链构建：

- JDK（`javac` / `jarsigner` / `keytool`）
- `tools/android-sdk/` 下的 `android.jar`（Robolectric android-all，API 23）、`r8.jar`（d8）、`aapt2.jar`

```bash
git clone https://github.com/Kzs-HAOS/kzs-mode-switch-app.git
cd kzs-mode-switch-app
HA_TOKEN='<长期令牌>' bash build.sh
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

宿主机常驻两个 systemd 服务（部署脚本见新仓库 [kzs-mode-switch-app](https://github.com/Kzs-HAOS/kzs-mode-switch-app) 的 `deploy/`）：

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

## 扩展：AFU 体脂秤（沃莱 / 蚂蚁阿福 AFU-WL-TZ-A1）接入

lephone 网关 App 现在同时作为 **AFU 体脂秤的主动 GATT 客户端**，把体重、阻抗和 BIA 估算接入 HA，全程仍**不触碰 WiFi**（手机 `wifi_on=0`）。

### 为什么必须主动连接

该秤在测量时**只广播身份信息，不广播体重数据**（参考 `carl-chang/afu_scale`、`Mzdyl/ant-afu-welland-scale-android`）。要拿读数必须 BLE 连接后订阅 GATT 通知：

| 项 | 值 |
| --- | --- |
| 体脂秤地址（实测） | `B0:82:AB:1B:9C:98`（public MAC，也会按广播名 `AFU*` 自动识别） |
| 服务 UUID | `0000ffb0-0000-1000-8000-00805f9b34fb` |
| 写特征 FFB1 | `0000ffb1-0000-1000-8000-00805f9b34fb`（写 20 字节用户信息帧） |
| 通知特征 FFB2 | `0000ffb2-0000-1000-8000-00805f9b34fb`（订阅 0xAC 测量报文） |

### 抓包（mi6，Android 15 rooted）

```bash
# 1) 开启完整 HCI snoop，并开关一次蓝牙使配置生效
adb shell "su -c 'setprop persist.bluetooth.btsnooplogmode full; svc bluetooth disable'"
adb shell "su -c 'svc bluetooth enable'"
# 2) 让蚂蚁阿福 App 连接体脂秤并上秤，然后取回日志
#    必须用 exec-out：普通 adb shell 的 PTY 会把二进制里的 0x0A 扩成 0D 0A 损坏文件
adb exec-out "su -c 'cat /data/misc/bluetooth/logs/btsnoop_hci.log'" > mi6_scale.btsnoop
```

- 解析 HCI ACL（handle=2）→ L2CAP CID=4 → ATT：`0x52` 写命令发往 handle `0x001f`（FFB1），`0x1b` 通知来自 handle `0x0021`（FFB2）。
- 用户信息帧（20 字节，`AC 27` 开头，校验=byte[2..18] 求和 & 0xFF）触发秤推送测量数据，实测：
  `ac 27 6b 23 e8 37 20 00 01 a0 00 00 0b 01 13 88 03 00 d0 e8`
- 测量通知（20 字节，`AC 29` 开头），实测稳定读数：
  `ac 29 80 68 bd 74 02 00 05 40 00 64 00 00 00 00 00 29 d5 02`
  - `[3..5]` 体重：`(byte[3]-0x68)*65536 + byte[4]*256 + byte[5]`，单位克（示例 `0x68,0xbd,0x74` → 48.50 kg）
  - `[6]==0x02` 稳定标志；`[8..9]` 阻抗大端（示例 `0x0540` = 1344 Ω）
  - 电量：`mode==2` 时在 `[11]`（`0x64`=100%，bit7=充电中），`mode==1` 时在 `[7]`
  - `[3]-0x68 < 0` 或体重≤0、阻抗<500Ω 的握手/无效包直接丢弃

### App 实现（GatewayService）

- 服务启动后每 10s 尝试连接体脂秤（默认 `B0:82:AB:1B:9C:98`，蓝牙扫描同时按名称 `AFU*` 刷新地址）；连接超时 15s 自动释放重试。
- 连接后自动发现服务 → 打开 FFB2 通知 → 写 CCCD → 写 20 字节用户信息帧（身高/年龄/性别可在 App「HomeAssistant 设置」里改，默认 170cm / 30 岁 / 男；格式与开源安卓版一致、时间戳动态生成）。
- 收到 0xAC 测量报文后更新读数；变化后 1.5s 防抖上报，并随 30s 周期一起刷新。
- 上报实体（HA REST API）：
  - `sensor.afu_scale_weight`：体重 kg（属性含 impedance / stable / battery / charging / last_measurement / raw）
  - `sensor.afu_scale_impedance`：阻抗 Ω
  - `sensor.afu_scale_bmi`、`sensor.afu_scale_body_fat`、`sensor.afu_scale_water`、`sensor.afu_scale_muscle`、`sensor.afu_scale_protein`、`sensor.afu_scale_bone`：BIA 估算（经验公式同 `afu_scale`，非医疗用途）
  - `binary_sensor.afu_scale_measuring`：称重变化后 15s 内为 on（`device_class=running`）

### 注意事项

- 该秤同一时间只接受一个 BLE 连接。**mi6 上的蚂蚁阿福必须先退出/关闭蓝牙**，否则 lephone 会一直连不上（实测已对 mi6 执行 `am force-stop com.antgroup.aijk.android` + `svc bluetooth disable`，并已恢复 `persist.bluetooth.btsnooplogmode=disabled`）。若以后在 mi6 重新打开蚂蚁阿福并连上秤，lephone 会断连并每 10s 重试，待 mi6 释放后自动恢复。
- 体脂秤闲置会休眠，需要踩一下唤醒；lephone 连接成功后，秤会持续推送当前读数（约 100~300ms 一包）。
- 实测：`HAGateway: scale conn state=2 status=0` → `services status=0` → `notify enable=true` → 用户信息写入成功 → 收到 `weight=48.50 impedance=1344 battery=100`，HA 返回 `201`/`200`；`wifi_on` 保持 `0`。

### 归入设备：蚂蚁阿福体脂秤（MQTT discovery + relay 桥）

REST API 直接写入的实体是 state-only，不在实体注册表里，因此无法在 HA UI 里"批量归入设备"。解决方式：用 HA 自带的 MQTT 集成发现 9 个实体并归入同一个设备，再由 relay 把 App 的 REST 上报转成 MQTT 发布。

- 设备：`蚂蚁阿福体脂秤`（identifiers `afu_scale_b082ab1b9c98`，manufacturer `Welland 沃莱`，model `AFU-WL-TZ-A1`）。
- discovery topic：`homeassistant/{sensor|binary_sensor}/afu_<key>/config`（retain），`state_topic=hagateway/afu_scale/<key>/state`。`unique_id=afu_<key>_b082ab1b9c98`，保证 HA 重启后仍归到同一设备。
- entity_id 说明：HA 会给 MQTT 实体加设备名前缀（中文转拼音），例如 `sensor.ma_yi_a_fu_ti_zhi_cheng_afu_ti_zhi_cheng_ti_zhong`，UI 里显示为"蚂蚁阿福体脂秤 AFU 体重"，不影响使用。
- relay 改造（`deploy/relay.py`）：解析手机 POST 的 `/api/states/sensor.afu_scale_*` 与 `binary_sensor.afu_scale_measuring`，把 state 发布到对应 MQTT topic 并回 200，**不再写 REST state-only 实体**；其它请求（如 `sensor.lephone_bt_gateway`）照常透明转发到 HA。
- MQTT 连接参数放现场文件 `/opt/kzs-hagateway/mqtt.conf`（`{"host","port","user","password"}`，权限 600，不进仓库）；模板示例见同目录注释。
- 迁移后旧的 `sensor.afu_scale_*` REST 实体已通过 `DELETE /api/states/<id>` 删除，避免与设备实体重复。

部署（一次性）：
```bash
# 装依赖（fnOS 系统 Python 受 PEP 668 保护）
sudo /usr/bin/python3 -m pip install --break-system-packages paho-mqtt
# 写 /opt/kzs-hagateway/mqtt.conf（600, root:root），内容 {"host":"10.0.0.178","port":1883,"user":"<mqtt用户>","password":"<密码>"}
# 替换 relay.py 后重启
sudo systemctl restart kzs-ha-relay
```

验证：`journalctl -u kzs-ha-relay | grep 'AFU MQTT'` 应看到 9 个 key 的发布；HA「设置 → 设备与服务 → 设备 → 蚂蚁阿福体脂秤」下应有 9 个实体且数值随称重更新。
