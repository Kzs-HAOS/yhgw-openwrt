#!/usr/bin/env bash
D=/root/openwrt/package/kernel/rtl8192cd/src
echo "=== CONFIG_WLAN_HAL_8822BE refs in cfg headers ==="
grep -rn "CONFIG_WLAN_HAL_8822BE" "$D/8192cd_cfg.h" "$D/8192cd.h" "$D/8192cd_headers.h" "$D/8192cd_compat.h" 2>/dev/null | head
echo "=== check .cmd file presence ==="
B=/root/openwrt/build_dir/target-mips_24kc_musl/linux-realtek_rtl960x/rtl8192cd
ls "$B"/.*osdep*.cmd 2>/dev/null
echo "=== makefile parse check: print chip defines ==="
cd "$B" || exit 0
grep -o -- "-DCONFIG_WLAN_HAL_[A-Z0-9]*" .8192cd_osdep.o.cmd 2>/dev/null | sort -u
