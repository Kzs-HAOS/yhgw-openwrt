#!/usr/bin/env bash
set -eu
W=/mnt/c/Users/Km070/Documents/Trae-CN/temp_20261204_01/tools
D=/root/openwrt/package/kernel/rtl8192cd/src
cp "$W/compat_618.h" "$D/compat_618.h"
# force-include compat header + relax legacy pointer diagnostics (GCC 14 permerror)
grep -q 'compat_618.h' "$D/config.mk" || cat >> "$D/config.mk" <<'EOF'

# OpenWrt: Linux 6.18 compatibility
ccflags-y += -include $(src)/compat_618.h
ccflags-y += -Wno-incompatible-pointer-types
EOF
tail -6 "$D/config.mk"
