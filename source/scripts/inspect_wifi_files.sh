#!/bin/bash
S=/root/openwrt/package/kernel/rtl8192cd
echo '=== 包内文件'; find "$S" -maxdepth 3 -type f | head -30
echo '=== 安装/配置文件相关 Makefile'; grep -nE 'install|conf|etc|files' "$S/Makefile" | head -30
echo '=== 源码中参数文件路径'
grep -rn 'ConfigTXPwrTrackingWithParaFile' "$S/src" | head
grep -rnE 'ParaFile|para_file|/etc/|\.conf' "$S/src/8192cd_headers.h" "$S/src/8192cd.c" 2>/dev/null | head -20
