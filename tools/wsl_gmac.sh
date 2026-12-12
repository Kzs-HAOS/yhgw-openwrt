#!/usr/bin/env bash
cd ~/openwrt || exit 1
F=$(echo build_dir/target-mips_24kc_musl/linux-realtek_rtl960x/linux-*/drivers/net/ethernet/realtek/rtl960x_gmac.c)
echo "FILE=$F"
grep -n 'alloc_netdev\|register_netdev\|ethernet-ports\|of_get_child\|port@\|dev_port_mapping\|napi\|MODULE_' "$F" | head -30
echo '-- probe / dts props --'
grep -n 'of_property\|of_get_property\|of_find_node' "$F" | head -20
echo '-- size --'
wc -l "$F"
