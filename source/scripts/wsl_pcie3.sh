#!/usr/bin/env bash
cd ~/openwrt || exit 1
F=$(echo build_dir/target-mips_24kc_musl/linux-realtek_rtl960x/linux-*/drivers/pci/controller/pcie-rtl960x.c)
echo "FILE=$F"
grep -n 'ETIMEDOUT\|Link Up Failed\|link_up\|ltssm\|phy_init\|phy_power_on\|reset_control\|devm_phy\|pcie_misc\|set_phy' "$F" | head -30
echo '== probe around link wait =='
grep -n -B8 -A8 'Link Up Failed' "$F"
echo '== misc node =='
grep -n -A8 'pcie_misc' target/linux/realtek/dts/rtl960x.dtsi | head -20
echo '== vendor pcie log context =='
grep -i -n -A3 -B3 pcie /mnt/c/Users/Km070/Documents/Trae-CN/temp_20261204_01/logs/kernel_boot.txt | head -40
