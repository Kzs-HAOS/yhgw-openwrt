#!/bin/bash
OD=/root/openwrt/staging_dir/toolchain-mips_24kc_gcc-14.4.0_musl/bin/mips-openwrt-linux-musl-objdump
cd /root/pcie_dis
$OD -D -b binary -m mips:micromips --adjust-vma=0x80000000 \
  --start-address=0x80000f00 --stop-address=0x80001280 vmlinux.bin > mm.s 2>&1
echo "== micromips sample:"
sed -n '5,40p' mm.s
echo "== writes to b8b2:"
grep -n "b8b2" mm.s | head -20
