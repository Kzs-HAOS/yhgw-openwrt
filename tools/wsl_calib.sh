#!/bin/bash
cd /root/pcie_dis
od -Ax -tx4 -j 128 -N 96 vmlinux.bin
cat > /tmp/calib.py <<'PY'
d = open('/root/pcie_dis/vmlinux.bin','rb').read()
for pat in (b'Linux version', b'rtl9607', b'RTL9607'):
    i = d.find(pat)
    print(pat, hex(i) if i >= 0 else 'not found')
PY
python3 /tmp/calib.py
