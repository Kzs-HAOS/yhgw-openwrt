#!/bin/bash
python3 - <<'EOF'
import re
p='/mnt/c/Users/Km070/Documents/Trae-CN/temp_20261204_01/stock_boot.log'
d=open(p,'rb').read().replace(b'\x00',b'').decode('utf-8','replace')
out2g=[]; out5g=[]
for l in d.splitlines():
    m=re.search(r'iwpriv (wlan[01])(-vap\d+)? set_mib (\S+)', l)
    if not m: continue
    iface,vap,arg=m.group(1),m.group(2),m.group(3)
    if vap: continue
    (out2g if iface=='wlan0' else out5g).append(arg)
open('/tmp/stock_mib_2g.txt','w').write('\n'.join(out2g)+'\n')
open('/tmp/stock_mib_5g.txt','w').write('\n'.join(out5g)+'\n')
print('2G count',len(out2g),'5G count',len(out5g))
print('--- 2G ---')
print('\n'.join(out2g))
EOF
