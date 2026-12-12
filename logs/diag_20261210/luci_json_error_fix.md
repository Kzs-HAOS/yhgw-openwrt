# LuCI「状态-概览」SyntaxError: Unexpected end of JSON input 修复记录（2026-12-10）

## 现象
用户截图：LuCI 概览页弹出红色错误 `SyntaxError: Unexpected end of JSON input`。

## 根因
- `/etc/board.json` 为 **0 字节**空文件（ROM 与备份里均无此文件）。
- LuCI 概览页加载时读取并 `JSON.parse` 该文件，解析空字符串必然抛此错。
- 这与 12-09 启用 WiFi 时 netifd 报的 `Failed to parse JSON string: unexpected end of data` / `PHY is undefined for device` 是**同一个空文件**，非新的故障。
- 该文件为空并非本次操作写坏：昨晚的操作（e2fsck 修 overlay、写 FT fix 驱动、启用 WiFi）全程未触碰 board.json；12-09 启 WiFi 时它已是空的，说明是你刷入的 snapshot 在首次启动时未成功生成该文件（残留空壳）。

## 修复
1. 备份空文件到 `/tmp/board.json.empty.bak`。
2. 运行标准工具 `/bin/board_detect /etc/board.json`：
   - 该工具逻辑为「仅当目标文件不存在或为空（`-s` 为假）时，逐个 source `/etc/board.d/*` 生成」；
   - 直接 sh 执行 board.d 脚本无效（依赖 `$CFG` 环境变量指向临时文件），必须用此工具本身。
   - 返回 `BD_RC=0`，生成 498 字节。
3. `/etc/init.d/rpcd restart` 刷新 RPC 服务。

## 验证
- `wc -c /etc/board.json` = 498 字节。
- `jsonfilter -i /etc/board.json -e @` 输出完整合法 JSON，含 4 个段：
  - `model`: id `youhua,yhgw-rtl9607c` / name `Youhua YHGW (RTL9607C)`
  - `led`: power、internet
  - `bridge`: switch
  - `network.lan.ports`: lan1-4, wlan0, wlan1
- `jsonfilter -e @.model.id` = `youhua,yhgw-rtl9607c`（可正常解析）。
- `ubus call system board` 返回完整 board_name/kernel/model。
- rpcd、uhttpd 进程正常；panic=0。

## 持久性
- `/etc` 位于 overlay（`/dev/mtdblock8` ext4，已修复健康），写入即持久。
- `board_detect` 只在文件为空时生成；现文件非空，后续重启不会再改写。修复稳定。

## 关于 COM6
- 排查中途一次探测零输出系命令内 `$(...)` 嵌套引号经逐字符发送后被 shell 解析异常，且 tee 目标目录当时不存在；非串口未接。复位 shell（Ctrl+C）后恢复正常。COM6 全程在线。

## 日志
`logs/diag_20261210/`：luci_json_probe.txt、bj_compare.txt、board_probe.txt、boardgen_check.txt、
board_match.txt、board_drygen.txt、board_detect_run.txt、board_json_final.txt、board_verify.txt、
board_final_check.txt。
