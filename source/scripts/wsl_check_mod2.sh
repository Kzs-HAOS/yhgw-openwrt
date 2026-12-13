#!/usr/bin/env bash
echo "== .pkgdir"
ls -l /root/openwrt/build_dir/target-mips_24kc_musl/linux-realtek_rtl960x/rtl8192cd/.pkgdir/kmod-rtl8192cd/lib/modules/6.18.55/rtl8192cd.ko 2>/dev/null
echo "== build TARGET_DIR"
ls -l /root/openwrt/build_dir/target-mips_24kc_musl/root-realtek/lib/modules/6.18.55/rtl8192cd.ko 2>/dev/null
echo "== staging root"
ls -l /root/openwrt/staging_dir/target-mips_24kc_musl/root-realtek/lib/modules/6.18.55/rtl8192cd.ko 2>/dev/null
echo "== ipk"
find /root/openwrt/bin -name 'kmod-rtl8192cd*' -o -name 'rtl8192cd*.ipk' | head
echo "== vmlinux-initramfs"
ls -l /root/openwrt/build_dir/target-mips_24kc_musl/linux-realtek_rtl960x/vmlinux-initramfs
echo "== embedded module size probe (search 9669752 marker impossible); check kzs"
grep -a -c 'kzs-5g' /root/openwrt/build_dir/target-mips_24kc_musl/linux-realtek_rtl960x/vmlinux-initramfs
