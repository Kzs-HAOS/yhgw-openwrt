#!/bin/bash
set -e
F=/root/openwrt/package/network/config/wifi-kzs/files/wifi-kzs.init
python3 - "$F" <<'PY'
import sys
p=sys.argv[1]
s=open(p).read()
old='\t/usr/sbin/hostapd -B /var/run/hostapd-kzs-5g.conf\n\tsleep 3\n\t/usr/sbin/hostapd -B /var/run/hostapd-kzs-2g.conf\n'
new='\t/usr/sbin/hostapd -B /var/run/hostapd-kzs-2g.conf\n\tsleep 3\n\t/usr/sbin/hostapd -B /var/run/hostapd-kzs-5g.conf\n'
assert old in s, 'pattern not found'
open(p,'w').write(s.replace(old,new,1))
print('swapped')
PY
sh -n "$F" && echo SYNTAX_OK
grep -n 'hostapd -B' "$F"
