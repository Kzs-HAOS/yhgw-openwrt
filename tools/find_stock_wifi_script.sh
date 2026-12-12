#!/bin/bash
R=/root/rtl/rootfs
echo '=== 包含 phyBandSelect 的脚本'
grep -rla 'phyBandSelect' "$R" 2>/dev/null | head -10
echo '=== 包含 set_mib 的脚本'
grep -rla 'set_mib' "$R" 2>/dev/null | head -10
