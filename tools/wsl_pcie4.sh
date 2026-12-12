#!/usr/bin/env bash
cd ~/openwrt || exit 1
echo '== pci controller files =='
ls target/linux/realtek/files-6.18/drivers/pci/controller/ 2>/dev/null || echo none
echo '== phy files =='
ls target/linux/realtek/files-6.18/drivers/phy/ 2>/dev/null
ls target/linux/realtek/files-6.18/drivers/phy/realtek/ 2>/dev/null || true
echo '== files containing Link Up Failed =='
grep -rln 'Link Up Failed' target/linux/realtek/ build_dir/target-mips_24kc_musl/linux-realtek_rtl960x/linux-6.18.55/drivers/pci/ 2>/dev/null | head
echo '== patches with pcie =='
ls target/linux/realtek/patches-6.18/ | grep -i pcie | head
