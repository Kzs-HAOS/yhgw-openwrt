# apk 访问官方源免 `--allow-untrusted` 修复

## 问题

本固件为本地构建，`/etc/apk/keys/` 里只有构建时生成的 `public-key.pem`（ECDSA，内容 `MFkwEw...DfqgeOCF...`）。而 `/etc/apk/repositories` 指向 OpenWrt 官方快照源 `https://downloads.openwrt.org/snapshots/packages/mips_24kc/{base,luci,packages}`，官方源用官方构建密钥签名。`apk` 校验签名时找不到官方公钥，报：

```
WARNING: ... packages.adb: UNTRUSTED signature
```

必须加 `--allow-untrusted` 才能装包，且可用包只有 133 个（源索引未加载）。

## 根因

apk-tools 3.0.5 依据 `/etc/apk/keys/*.pem` 校验仓库 `packages.adb` 的签名。设备缺 OpenWrt 官方快照签名公钥 `openwrt-snapshots.pem`。

关键：官方 apk 公钥文件名是 `openwrt-snapshots.pem`，来自 OpenWrt `keyring.git` 仓库的 `apk/` 目录（`package/system/openwrt-keyring/Makefile` 的 `CONFIG_USE_APK` 分支可见）。

## 修复内容

1. **官方公钥**（`openwrt-snapshots.pem`，178 字节，ECDSA P-256）：
   ```
   -----BEGIN PUBLIC KEY-----
   MFkwEwYHKoZIzj0CAQYIKoZIzj0DAQcDQgAEqDM0+yparYvbHosRPBhvT5Z3MEXz
   AFYrTnqJrnURywsKpD+ZKCLjPluvoHe/FABIvIuHLvICALA3IMjhm0Z0cA==
   -----END PUBLIC KEY-----
   ```
   MD5 `d9f2fcf03493a875dd076668a7d828f9`，来源 `https://raw.githubusercontent.com/openwrt/keyring/master/apk/openwrt-snapshots.pem`。
   放置到 `/etc/apk/keys/openwrt-snapshots.pem`。

2. **清理旧格式源**：主 `/etc/apk/repositories` 原本是无 `.adb` 后缀的目录 URL，apk v3 会尝试拉取已废弃的 `APKINDEX.tar.gz` → `wget: exited with error 8`。改为仅注释说明，实际源由 `/etc/apk/repositories.d/distfeeds.list`（已是 `packages.adb` 新格式）提供。

3. **补 luci 源**：`distfeeds.list` 缺 luci，追加到 `/etc/apk/repositories.d/customfeeds.list`（sysupgrade 不会覆盖此文件）：
   ```
   https://downloads.openwrt.org/snapshots/packages/mips_24kc/luci/packages.adb
   ```

## 验证

设备现场（10.0.0.2）：
```
# 修复前：UNTRUSTED signature，133 distinct packages available
# 修复后：
$ apk update
 [https://downloads.openwrt.org/snapshots/packages/mips_24kc/luci/packages.adb]
 [https://downloads.openwrt.org/snapshots/packages/mips_24kc/base/packages.adb]
 [https://downloads.openwrt.org/snapshots/packages/mips_24kc/packages/packages.adb]
 9338 distinct packages available

$ apk add --no-cache htop      # 未加 --allow-untrusted
(3/3) Installing htop (3.5.3-r1)
OK: 15.7 MiB in 136 packages
$ which htop
/usr/bin/htop
```
（仅剩 `targets/realtek/rtl960x/packages` 一条 404 warning —— 官方 snapshots 无此自编译 target，属预期，不影响官方源装包。）

## 持久化（镜像固化）

- 源码树：`package/base-files/files/etc/apk/keys/openwrt-snapshots.pem`（`base-files` 安装规则 `$(CP) ./files/* $(1)/` 会自动带上，任何重新 `make` 都包含）。
- 成品镜像：`firmware/root.bin` 已重打包固化公钥 + 干净 repos。新 MD5 `4043dc81001e2b23b62823ee7f4be3d2`（旧 `3ebba4b121e0fe04bf1bd0cff70c2be3` 备份在 `staging/root.bin.bak_before_apkkey`）。
  - 校验：新旧 root.bin 文件清单 diff 仅多出 `etc/apk/keys/openwrt-snapshots.pem` 与变更 `etc/apk/repositories`，其余文件一致，WiFi/overlay/USB/argon/AGH 等固化内容未受影响。
- 重打包脚本：`source/scripts/repack_root_apkkey.sh`（可复现）。

## 现场设备处置

当前运行设备已即时生效（公钥写入 `/etc/apk/keys/`、清理 repositories、补 luci 源），无需重启即可 `apk add`。若设备恢复出厂/重刷，刷入新 root.bin 即自带修复。
