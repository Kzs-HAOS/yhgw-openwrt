#!/bin/bash
set -e
F=/root/openwrt/package/network/config/wifi-kzs/files/wifi-kzs.init
python3 - "$F" <<'PY'
import sys,re
p=sys.argv[1]
s=open(p).read()
start=s.index('\tcat > /var/run/hostapd-kzs.conf <<EOC')
end=s.index('/usr/sbin/hostapd -f /tmp/hostapd.log -B /var/run/hostapd-kzs.conf', start)
end=s.index('\n', end)+1
new='''\t# 两个射频各自启动一个 hostapd：合在一个进程里时驱动只允许
\t# 最后一个 start_ap 生效，会让另一个射频停留在 AP 但无 beacon。
\tcat > /var/run/hostapd-kzs-5g.conf <<EOC
interface=wlan0
driver=nl80211
ssid=kzs-5g
hw_mode=a
channel=36
wpa=2
wpa_passphrase=12345678
wpa_key_mgmt=WPA-PSK
rsn_pairwise=CCMP
EOC

\tcat > /var/run/hostapd-kzs-2g.conf <<EOC
interface=wlan1
driver=nl80211
ssid=kzs
hw_mode=g
channel=6
wpa=2
wpa_passphrase=12345678
wpa_key_mgmt=WPA-PSK
rsn_pairwise=CCMP
EOC

\t/usr/sbin/hostapd -B /var/run/hostapd-kzs-5g.conf
\tsleep 3
\t/usr/sbin/hostapd -B /var/run/hostapd-kzs-2g.conf
'''
s=s[:start]+new+s[end:]
open(p,'w').write(s)
print('ok')
PY
sh -n "$F" && echo SYNTAX_OK
sed -n '66,110p' "$F"
