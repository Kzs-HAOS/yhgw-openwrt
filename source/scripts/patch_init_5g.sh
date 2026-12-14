#!/bin/bash
set -e
F=/root/openwrt/package/network/config/wifi-kzs/files/wifi-kzs.init
python3 - "$F" <<'PY'
import sys
p=sys.argv[1]
s=open(p).read()
block = '''\t# 5G（本机 wlan0，8822B）同样需要 opmode=16 才允许 cfg80211 start_ap；
\t# 同时把 WPA2 口令写进 MIB，驱动内部完成 4 次握手。
\tfor m in opmode=16 phyBandSelect=2 band=76 ssid=kzs-5g \\
\t\t regdomain=13 txpwr_lmt_index=4 led_type=60 lifetime=0 \\
\t\t countrycode=1 countrystr=US bcnint=100 channel=0 \\
\t\t basicrates=15 oprates=4095 autorate=1 rtsthres=2347 \\
\t\t fragthres=2346 expired_time=30000 preamble=0 hiddenAP=0 \\
\t\t dtimperiod=1 aclnum=0 aclmode=0 autoch_timeout=0 \\
\t\t stactrl_enable=0 wsc_enable=0 authtype=2 \\
\t\t wpa_cipher=2 wpa2_cipher=8 psk_enable=3 passphrase=Km070919 \\
\t\t gk_rekey=86400 dot11IEEE80211W=0 enableSHA256=0 encmode=2 \\
\t\t rm_activated=0 BssTransEnable=0 802_1x=1 deny_legacy=0 \\
\t\t lgyEncRstrct=15 shortGI20M=1 shortGI40M=1 shortGI80M=1 \\
\t\t qos_enable=1 use40M=2 2ndchoffset=1 coexist=0 \\
\t\t wifi_specific=2 cts2self=1 disable_protection=1 block_relay=0; do
\t\t/usr/sbin/mibset wlan0 "$m" >>/tmp/mib-5g.log 2>&1
\tdone

'''
if 'mib-5g.log' not in s:
    s = s.replace('\tip link set wlan1 up\n', block + '\tip link set wlan1 up\n', 1)
open(p,'w').write(s)
print('ok')
PY
grep -n 'mib-5g\|mibset wlan0' "$F" | head
