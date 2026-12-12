#!/bin/bash
set -e
OUT=/root/pcie_dis
mkdir -p $OUT
cd /mnt/c/Users/Km070/Documents/Trae-CN/temp_20261204_01/dumps/mtd

python3 - <<'EOF'
import lzma, struct
d=open('mtd4_k0.bin','rb').read()
print('uImage magic:', d[:4])
size=struct.unpack('>I', d[12:16])[0]
load=struct.unpack('>I', d[16:20])[0]
print('data size', size, 'load', hex(load))
raw=lzma.decompress(d[64:64+size], format=lzma.FORMAT_ALONE)
open('/root/pcie_dis/vmlinux.bin','wb').write(raw)
print('decompressed', len(raw))
EOF

OD=/root/openwrt/staging_dir/toolchain-mips_24kc_gcc-14.4.0_musl/bin/mips-openwrt-linux-musl-objdump
cd /root/pcie_dis
$OD -D -b binary -m mips:isa32r2 --adjust-vma=0x80000000 \
    --start-address=0x80000d00 --stop-address=0x80001300 vmlinux.bin > pci_phy.s 2>&1 || true
wc -l pci_phy.s
sed -n '1,200p' pci_phy.s
