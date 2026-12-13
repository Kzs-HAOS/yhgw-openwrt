#!/bin/bash
python3 - <<'EOF'
import re
p='/mnt/c/Users/Km070/Documents/Trae-CN/temp_20261204_01/stock_boot.log'
d=open(p,'rb').read().replace(b'\x00',b'').decode('utf-8','replace')
lines=d.splitlines()
pat=re.compile(r'iwpriv|set_mib|get_mib|iwconfig|wlan[01].*(up|down)|rfe|phyBand|BoardType',re.I)
for i,l in enumerate(lines,1):
    if 4200 <= i <= 6000 and pat.search(l):
        print(i, l.strip()[:170])
EOF
