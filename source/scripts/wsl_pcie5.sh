#!/usr/bin/env bash
cd ~/openwrt/target/linux/realtek/files-6.18 || exit 1
echo '== pcie-realtek.c funcs =='
grep -n '^static\|^int\|^void\|Link Up Failed\|GEN2\|gen2\|revB\|IC-B\|port %d\|writel\|readl' drivers/pci/controller/pcie-realtek.c | head -60
echo '== line count =='
wc -l drivers/pci/controller/pcie-realtek.c drivers/phy/phy-rtk-pcie.c
