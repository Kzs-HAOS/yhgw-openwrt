#!/usr/bin/env bash
D=/root/openwrt/build_dir/target-mips_24kc_musl/linux-realtek_rtl960x/rtl8192cd/.8192cd_osdep.o.d
ls -l "$D"
echo "=== RTL8822B headers included ==="
grep -o 'WlanHAL/RTL88XX/RTL8822B[^ ]*' "$D" | sort -u | head -10
echo "=== Hal8822BCfg count ==="
grep -c 'Hal8822BCfg' "$D"
echo "=== HalPrecompInc count ==="
grep -c 'HalPrecompInc' "$D"
