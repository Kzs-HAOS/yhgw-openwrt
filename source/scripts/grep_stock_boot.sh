#!/bin/bash
python3 - <<'EOF'
import re
p='/mnt/c/Users/Km070/Documents/Trae-CN/temp_20261204_01/stock_boot.log'
d=open(p,'rb').read().replace(b'\x00',b'').decode('utf-8','replace')
pat=re.compile(r'IQK|PHY_Config|TxPowerTrack|MAC_PHY|Parameter|RL62|rfe|RF\s|antenna|PA_|LNA|Band|band|efuse|EFUSE',re.I)
for i,l in enumerate(d.splitlines(),1):
    if pat.search(l):
        print(i, l[:160])
EOF
