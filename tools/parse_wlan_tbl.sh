#!/bin/bash
python3 - <<'EOF'
import re
p='/mnt/c/Users/Km070/Documents/Trae-CN/temp_20261204_01/dumps/mtd/mtd3_config.bin'
d=open(p,'rb').read()
txt=''.join(chr(b) if 32<=b<127 else ' ' for b in d)
# 找出所有 WLAN 相关 Dir 块并打印关键字段
for m in re.finditer(r'<Dir Name="(WLAN[^"]*)"\s*(<!--index=\d+-->)?>', txt):
    start=m.start()
    end=txt.find('</Dir>', start)
    block=txt[start:end]
    fields={}
    for vm in re.finditer(r'<Value Name="([^"]+)" Value="([^"]*)"/>', block):
        k,v=vm.group(1),vm.group(2)
        if k.lower() in ('ssid','wlanband','wlandisabled','hidessid','bcnadvtisement','channel','txpower','wlanmode','fixedtxrate','bandwidth','country','wlanchannel','currentchannel','autochannel'):
            fields[k]=v
    if fields:
        print(m.group(1), m.group(2) or '', fields)
EOF
