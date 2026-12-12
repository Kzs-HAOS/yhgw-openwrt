#!/usr/bin/env bash
cd ~/openwrt || exit 1
awk '/pcie@18b/,/^\t};/' target/linux/realtek/dts/rtl960x.dtsi | head -50
echo '== pcie driver props =='
D=$(echo build_dir/target-mips_24kc_musl/linux-realtek_rtl960x/linux-*/drivers/pci/controller/)
grep -rn 'of_property\|reset\|perst\|link_up\|-145\|ETIMEDOUT' "$D/pcie-rtl960x.c" 2>/dev/null | head -20
ls "$D" | head
