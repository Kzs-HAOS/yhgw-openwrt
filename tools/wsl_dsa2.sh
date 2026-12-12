#!/usr/bin/env bash
cd ~/openwrt || exit 1
KDIR=$(echo build_dir/target-mips_24kc_musl/linux-realtek_rtl960x/linux-*/)
echo "KDIR=$KDIR"
echo '== kernel .config dsa/switch =='
grep -nE 'CONFIG_NET_DSA|CONFIG_RTL83|CONFIG_RTL930|CONFIG_MDIO_REALTEK|CONFIG_NET_RTL' "$KDIR/.config" | head -30
echo '== switch0 node in dtsi =='
grep -n -A25 'switch0' target/linux/realtek/dts/rtl960x.dtsi | head -45
echo '== drivers matching 9607 =='
grep -rln 'rtl9607' "$KDIR/drivers/net/dsa/" "$KDIR/drivers/net/ethernet/realtek/" 2>/dev/null | head
