#!/bin/bash
set -e
F=/root/openwrt/package/network/config/wifi-kzs/files/wifi-kzs.init
python3 - "$F" <<'PY'
import sys,re
p=sys.argv[1]
s=open(p).read()
# remove current up/sleep lines
s=s.replace("\tip link set wlan1 up\n\tip link set wlan0 up\n\tsleep 1\n\n","",1)
# insert up before the 2.4G comment
marker="\t# 2.4G（本机 wlan1）"
up="\t# 先把两个接口 up 起来，射频初始化会重置 MIB，随后再写 MIB。\n\tip link set wlan1 up\n\tip link set wlan0 up\n\tsleep 2\n\n"
if '先把两个接口 up' not in s:
    s=s.replace(marker, up+marker, 1)
open(p,'w').write(s)
print('ok')
PY
sh -n "$F" && echo SYNTAX_OK
grep -n 'ip link set wlan\|mibset wlan' "$F" | head -n 8
