#!/bin/bash
set -e
F=/root/openwrt/package/network/config/wifi-kzs/files/wifi-kzs.init
python3 - "$F" <<'PY'
import sys
p=sys.argv[1]
s=open(p).read()
old='\t/usr/sbin/hostapd -B /var/run/hostapd-kzs-5g.conf\n'
new='\t/usr/sbin/hostapd -d /var/run/hostapd-kzs-5g.conf 2>&1 | logger -t h5dbg &\n'
assert old in s, 'pattern missing'
open(p,'w').write(s.replace(old,new,1))
print('ok')
PY
sh -n "$F" && echo SYNTAX_OK
grep -n 'hostapd' "$F" | tail -n 4
