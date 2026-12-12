#!/bin/bash
set -e
F=/root/openwrt/package/network/config/wifi-kzs/files/wifi-kzs.init
python3 - "$F" <<'PY'
import sys
p=sys.argv[1]
s=open(p).read()
if 'init.d/wpad stop' not in s:
    s=s.replace("\t# 2.4G（本机 wlan1）",
                "\t# 关闭 netifd 的 wpad，避免它重配 phy 干扰自管 AP。\n\t/etc/init.d/wpad stop 2>/dev/null\n\tkillall hostapd 2>/dev/null\n\tsleep 1\n\n\t# 2.4G（本机 wlan1）",1)
if '-f /tmp/hostapd.log' not in s:
    s=s.replace('/usr/sbin/hostapd -B /var/run/hostapd-kzs.conf',
                '/usr/sbin/hostapd -f /tmp/hostapd.log -B /var/run/hostapd-kzs.conf',1)
open(p,'w').write(s)
print("patched")
PY
grep -n 'wpad\|hostapd -f' "$F"
