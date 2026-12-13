#!/bin/bash
set -u
try() {
  url="$1"
  out=/tmp/fw_try.bin
  curl -L --max-time 60 -sS -o "$out" "$url" || { echo "ERR $url"; return; }
  sz=$(stat -c%s "$out" 2>/dev/null || echo 0)
  magic=$(xxd -p -l 2 "$out" 2>/dev/null)
  head -c 40 "$out" | grep -q 'Not Found\|404' && { echo "404 $url"; return; }
  echo "$sz $magic $url"
}
P=rtlwifi/rtl8192eefw.bin
for repo in armbian/firmware openwrt/firmware librem5/firmware RPi-Distro/firmware-nonfree; do
  for br in master main; do
    try "https://gh-proxy.com/https://raw.githubusercontent.com/$repo/$br/$P"
  done
done
