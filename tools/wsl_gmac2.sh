#!/usr/bin/env bash
cd ~/openwrt || exit 1
F=$(echo build_dir/target-mips_24kc_musl/linux-realtek_rtl960x/linux-*/drivers/net/ethernet/realtek/rtl960x_gmac.c)
echo "FILE=$F"
grep -n -i 'vlan\|pvid\|switch\|port\|0x1b000000\|syscon\|regmap\|serdes' "$F" | head -40
echo '== dtsi gmac/switch/ethernet nodes =='
grep -n -B2 -A12 'gmac0:' target/linux/realtek/dts/rtl960x.dtsi | head -40
echo '== pci in config =='
grep -nE 'CONFIG_PCI|CONFIG_PCIE|CONFIG_RTL8822|CONFIG_RTLWIFI|CONFIG_SSB' target/linux/realtek/rtl960x/config-6.18 | head -20
