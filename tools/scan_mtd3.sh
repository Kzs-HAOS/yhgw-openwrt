#!/bin/bash
python3 - <<'EOF'
import re
p='/mnt/c/Users/Km070/Documents/Trae-CN/temp_20261204_01/dumps/mtd/mtd3_config.bin'
d=open(p,'rb').read()
print('size',len(d))
kws=[b'SSID',b'ssid',b'wlan',b'Wlan',b'Channel',b'channel',b'TxPower',b'txpower',b'rtl8192',b'wireless',b'Wireless',b'GD_925',b'2.4G',b'5G',b'Band',b'band']
for kw in kws:
    idxs=[m.start() for m in re.finditer(re.escape(kw),d)][:6]
    if idxs:
        print('==',kw.decode('latin1'),[hex(i) for i in idxs])
        for i in idxs[:3]:
            s=d[max(0,i-40):i+80]
            print('   ', ''.join(chr(b) if 32<=b<127 else '.' for b in s))
EOF
