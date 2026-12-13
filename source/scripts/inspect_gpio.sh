#!/bin/bash
# 查看 otto GPIO 驱动的寄存器布局
F=/root/openwrt/build_dir/target-mips_24kc_musl/linux-realtek_rtl960x/linux-6.18.55/drivers/gpio/gpio-realtek-otto.c
grep -nE 'RTL_GPIO_|GPIO_PORTS_REVERSED|bank_read|bank_write|reg_base|DAT|DIR|ports' "$F" | head -60
