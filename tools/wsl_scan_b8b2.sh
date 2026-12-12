#!/bin/bash
cd /root/pcie_dis
cat > /tmp/scan_b8b2.py <<'PY'
import re
d = open('/root/pcie_dis/vmlinux.bin','rb').read()
pats = [b'\xb8\xb2\x10\x00', b'\x3c\x08\xb8\xb2', b'\x3c\x09\xb8\xb2', b'\xb8\xb2\x00\x00']
for p in pats:
    offs = [hex(m.start()) for m in re.finditer(re.escape(p), d)][:5]
    print(p.hex(), offs)
PY
python3 /tmp/scan_b8b2.py
OD=/root/openwrt/staging_dir/toolchain-mips_24kc_gcc-14.4.0_musl/bin/mips-openwrt-linux-musl-objdump
$OD -D -b binary -m mips:isa32r2 --adjust-vma=0x80000000 \
  --start-address=0x80000f80 --stop-address=0x80001180 vmlinux.bin | sed -n '1,80p'
