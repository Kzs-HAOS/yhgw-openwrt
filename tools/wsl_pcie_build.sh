#!/usr/bin/env bash
set -e
cd ~/openwrt
K=build_dir/target-mips_24kc_musl/linux-realtek_rtl960x/linux-6.18.55
cp target/linux/realtek/files-6.18/drivers/pci/controller/pcie-realtek.c "$K/drivers/pci/controller/pcie-realtek.c"
cp target/linux/realtek/files-6.18/drivers/phy/realtek/phy-rtk-pcie.c "$K/drivers/phy/realtek/phy-rtk-pcie.c"
touch "$K/drivers/pci/controller/pcie-realtek.c" "$K/drivers/phy/realtek/phy-rtk-pcie.c"
echo copied
export PATH=/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin
export FORCE_UNSAFE_CONFIGURE=1
make -j6 > build.log 2>&1 || true
tail -2 build.log
ls -l bin/targets/realtek/rtl960x/*youhua*initramfs-kernel.bin
