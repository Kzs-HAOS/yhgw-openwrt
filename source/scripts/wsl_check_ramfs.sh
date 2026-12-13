#!/usr/bin/env bash
V=/root/openwrt/build_dir/target-mips_24kc_musl/linux-realtek_rtl960x/vmlinux-initramfs
for s in RTKWiFi0 v000010ECd0000B822 v000010ECd0000818B 8192cd_init_pci; do
  printf '%s: ' "$s"
  grep -a -c "$s" "$V"
done
