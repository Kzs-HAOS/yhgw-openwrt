#!/bin/bash
grep -n -A14 'youhua,yhgw-rtl9607c' /root/openwrt/target/linux/realtek/base-files/etc/board.d/01_leds
echo '=== 02_network youhua'
grep -n -A8 'youhua,yhgw-rtl9607c' /root/openwrt/target/linux/realtek/base-files/etc/board.d/02_network
