#!/usr/bin/env bash
echo "== build_dir root-realtek module:"
ls -l /root/openwrt/build_dir/target-mips_24kc_musl/root-realtek/lib/modules/6.18.55/rtl8192cd.ko 2>/dev/null
echo "== staging root-realtek module:"
ls -l /root/openwrt/staging_dir/target-mips_24kc_musl/root-realtek/lib/modules/6.18.55/rtl8192cd.ko 2>/dev/null
echo "== pkgdir module:"
ls -l /root/openwrt/build_dir/target-mips_24kc_musl/linux-realtek_rtl960x/rtl8192cd/.pkgdir/kmod-rtl8192cd/lib/modules/6.18.55/rtl8192cd.ko 2>/dev/null
echo "== image:"
ls -l /root/openwrt/bin/targets/realtek/rtl960x/*initramfs-kernel.bin
echo "== image build log mentions:"
grep -n 'rtl8192cd' /tmp/image_build.log | tail -20
echo "== initramfs root listing:"
ls /root/openwrt/build_dir/target-mips_24kc_musl/linux-realtek_rtl960x/*/ 2>/dev/null | head
find /root/openwrt/build_dir/target-mips_24kc_musl/linux-realtek_rtl960x -maxdepth 2 -name '*initramfs*' -o -maxdepth 2 -name 'root-*' | head
