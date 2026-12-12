# SPDX-License-Identifier: GPL-2.0-only

# 友华 RTL9607C 天翼网关（YHGW）
define Device/youhua_yhgw-rtl9607c
  SOC := rtl9607
  DEVICE_VENDOR := Youhua
  DEVICE_MODEL := YHGW (RTL9607C)
  KERNEL_SIZE := 8m
  IMAGE_SIZE := 65m
  $(Device/kernel-lzma)
  # 仅生成 initramfs，用于内存启动验证；不要刷入原厂 Flash
  IMAGES := sysupgrade.bin
  IMAGE/sysupgrade.bin := append-rootfs | pad-rootfs | sysupgrade-tar rootfs=$$$$@ | append-metadata
endef
TARGET_DEVICES += youhua_yhgw-rtl9607c
