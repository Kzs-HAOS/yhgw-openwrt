#!/usr/bin/env bash
cd ~/openwrt || exit 1
echo '== phy nodes in dtsi =='
grep -n -A12 'pcie0_phy:' target/linux/realtek/dts/rtl960x.dtsi
grep -n -A12 'pcie1_phy:' target/linux/realtek/dts/rtl960x.dtsi
echo '== reference board dts pcie =='
grep -n -A4 'pcie0\|pcie1\|pcie0_phy\|pcie1_phy' target/linux/realtek/dts/rtl9607_bt-pon_bt-g711ax.dts
echo '== our dts pcie =='
grep -n -A4 'pcie0\|pcie1' target/linux/realtek/dts/rtl9607_youhua_yhgw.dts
echo '== vendor boot log pcie lines =='
grep -i -n 'pcie' /mnt/c/Users/Km070/Documents/Trae-CN/temp_20261204_01/logs/kernel_boot.txt | head -20
