# 开发工具集（MIPS / mips_24kc / musl）

用与本固件相同的 OpenWrt 工具链（GCC 14.4.0 + musl，目标 `mips_24kc`）交叉编译的原生工具包，供友华 YHGW / 电信 PT925G（RTL9607C）使用。

---

## 一、关于 Docker（重要结论）

**Docker 在这台设备上不可行**，这是架构与资源的硬性限制，不是配置问题：

1. **上游架构排除**：OpenWrt 官方 `dockerd` / `runc` / `containerd` 的 Makefile 明确用 `filter-out mips mips64 mipsel mips64el` 把 MIPS 从支持架构中剔除——在 menuconfig 中根本选不中，编译期直接拒绝。
2. **无 MIPS 镜像生态**：Docker Hub 的官方镜像只有 amd64/arm64/armv7 等架构，MIPS 大端没有对应的镜像层，即使强行编译 daemon 也无镜像可运行。
3. **资源不足**：设备可用内存约 98 MB（总量 246 MB），overlay 仅 90 MB（且已用 88%）；Docker daemon 常驻内存即超过可用量，镜像存储也无空间。

**替代方案**：需要隔离环境时，可用本工具集中的 `tmux` 做会话管理、`bash` 做脚本开发；若确实需要容器语义，正确做法是在 PC 上用 Docker/WSL 交叉编译出静态二进制，再把产物复制到设备运行——本工具集就是按这个思路产出的。

---

## 二、工具清单（真机已验证可运行）

| 工具 | 版本 | 用途 | 验证 |
| --- | --- | --- | --- |
| `bash` | 5.3 | 完整 shell，脚本开发 | GNU bash 5.3.20 运行通过 |
| `nano` | 9.3 | 文本编辑器 | GNU nano 9.3 运行通过 |
| `htop` | 3.5.3 | 交互式进程/资源监控 | htop 3.5.3 运行通过 |
| `curl` | 8.23.0 | HTTP/HTTPS 调试（mbedTLS + nghttp2） | curl 8.23.0 运行通过 |
| `tree` | 2.3.1 | 目录树查看 | tree v2.3.1 运行通过 |
| `lsof` | 4.99.7 | 查看打开的文件/端口占用 | lsof 4.99.7 运行通过 |
| `tmux` | 3.8 | 终端复用/会话保持 | tmux 3.8 运行通过 |
| `unzip` | 6.0 | ZIP 解压 | UnZip 6.00 运行通过 |
| `file` | 5.45 | 文件类型识别 | file-5.45 运行通过 |
| `grep` | 3.12 | GNU grep（系统 busybox 版已够用） | 已编译归档 |
| `sed` | 4.10 | GNU sed（同上） | 已编译归档 |

> `rsync` 未收录：其依赖链中的 `glib2` 在本交叉编译环境编译失败，且 rsync 非日常必需。其余工具的依赖库均已一并编译归档。

`packages/` 目录含 44 个 apk（11 个工具 + 33 个运行库），均为 `mips_24kc` 架构，与固件同源。

---

## 三、U 盘部署（本机已完成）

本机 U 盘已合并为**单一 ext4 分区**（14.5 GB，标签 `DEVTOOLS`），原 Ventoy/PE 分区已清除。工具安装在 `/mnt/usb/sda1/devtools/`，全部落在 U 盘，不占用仅剩 9.2 MB 的 overlay。

目录结构：

```
/mnt/usb/sda1/devtools/
├── dt                    # 启动包装器：设置 PATH 与 LD_LIBRARY_PATH
├── apk/                  # 44 个 apk 原件（便于重装）
├── bin/                  # bash、grep、sed
├── usr/bin/              # curl、htop、nano、tmux、unzip 等
├── usr/sbin/             # tree
└── usr/lib/              # 59 个动态库（libcurl/libmagic/liblzma 等）
```

### 使用方法

通过 `dt` 包装器运行，自动带上库路径和 PATH：

```sh
DT=/mnt/usb/sda1/devtools
$DT/dt htop                 # 运行 htop
$DT/dt curl -I https://x.com
$DT/dt nano /etc/config/network
$DT/dt sh -c 'bash --version'
```

若需在当前 shell 中长期使用，可临时导入环境：

```sh
export D=/mnt/usb/sda1/devtools
export LD_LIBRARY_PATH=$D/usr/lib:$LD_LIBRARY_PATH
export PATH=$D/bin:$D/usr/bin:$D/usr/sbin:$PATH
htop                        # 之后可直接调用
```

U 盘由 `/etc/init.d/usb-mount` 的 `usbmountd` 每 3 秒轮询自动挂载到 `/mnt/usb/sda1`；ext4 分区可被正确识别，重启后自动恢复。

---

## 四、重新编译（可选）

构建环境与固件同源：WSL 中 `/root/openwrt`，目标 `mips_24kc`。

```bash
cd /root/openwrt
# 1. 注册 feed 索引
./scripts/feeds install nano htop curl tree lsof tmux rsync bash unzip file grep sed
# 2. 备份现有配置，启用目标包
cp .config .config.bak
for p in tree nano htop curl lsof bash tmux unzip file grep sed; do
  echo "CONFIG_PACKAGE_$p=y" >> .config
done
yes "" | make oldconfig
# 3. 编译
make package/feeds/packages/{tree,nano,htop,lsof,curl,bash,tmux,unzip,file,grep,sed}/compile -j4
# 4. 恢复固件配置（避免污染后续固件构建）
cp .config.bak .config
```

产物为 apk 格式（本构建启用 `CONFIG_USE_APK=y`），位于 `bin/packages/mips_24kc/packages/`。

注意：本构建中 `glib2` 编译失败（缺 feed 依赖），会阻塞通过 `make package/compile` 的整体编译；逐个指定目标包可绕过。

---

## 五、校验

| 项目 | 值 |
| --- | --- |
| 目标架构 | mips_24kc（MIPS 大端，musl） |
| 工具链 | GCC 14.4.0 |
| 内核 | Linux 6.18.55 |
| apk 数量 | 44（packages/） |
| 归档总大小 | 约 3.3 MB |
| U 盘工具占用 | 8.9 MB / 14.5 GB |
