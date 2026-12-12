#!/usr/bin/env bash
set -eu
SRC=/mnt/c/Users/Km070/Documents/Trae-CN/temp_20261204_01/build/bsp
cd ~/openwrt

cp "$SRC/rtl9607c-yhgw.dts" target/linux/realtek/dts/rtl9607_youhua_yhgw.dts
echo "dts copied"

if ! grep -q 'Device/youhua_yhgw' target/linux/realtek/image/rtl960x.mk; then
cat >> target/linux/realtek/image/rtl960x.mk <<'EOF'

define Device/youhua_yhgw
  SOC := rtl9607
  DEVICE_VENDOR := Youhua
  DEVICE_MODEL := YHGW
  KERNEL_SIZE := 8m
  IMAGE_SIZE := 65m
  $(Device/kernel-lzma)
  IMAGE/sysupgrade.bin := append-rootfs | pad-rootfs | sysupgrade-tar rootfs=$$$$@ | append-metadata
endef
TARGET_DEVICES += youhua_yhgw
EOF
echo "device appended"
fi

cat > .config <<'EOF'
CONFIG_TARGET_realtek=y
CONFIG_TARGET_realtek_rtl960x=y
CONFIG_TARGET_DEVICE_realtek_rtl960x_DEVICE_youhua_yhgw=y
CONFIG_TARGET_ROOTFS_INITRAMFS=y
CONFIG_TARGET_ROOTFS_SQUASHFS=y
CONFIG_TARGET_MULTI_PROFILE=n
CONFIG_SIGNED_PACKAGES=n
CONFIG_PACKAGE_dropbear=n
CONFIG_PACKAGE_firewall4=y
EOF

make defconfig V=s 2>&1 | tail -30
echo "== device selected =="
grep -E 'CONFIG_TARGET_DEVICE_realtek_rtl960x|CONFIG_TARGET_ROOTFS_INITRAMFS' .config
