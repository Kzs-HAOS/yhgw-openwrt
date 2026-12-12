#!/usr/bin/env bash
P="jameywine/GPL-for-GP3000/main/linux-5.10.x/drivers/net/wireless/realtek/rtl8192cd/Makefile"
declare -a URLS=(
  "https://gh-proxy.com/https://raw.githubusercontent.com/$P"
  "https://ghproxy.net/https://raw.githubusercontent.com/$P"
  "https://raw.gitmirror.com/$P"
  "https://cdn.statically.io/gh/$P"
  "https://raw.githack.com/$P"
  "https://ghproxy.cc/https://raw.githubusercontent.com/$P"
)
for u in "${URLS[@]}"; do
  out=/tmp/bench_$(echo "$u" | md5sum | cut -c1-6)
  t0=$(date +%s%N)
  curl -sL --max-time 40 -o "$out" "$u"
  rc=$?
  t1=$(date +%s%N)
  ms=$(( (t1 - t0) / 1000000 ))
  sz=$(wc -c < "$out" 2>/dev/null)
  echo "rc=$rc ${ms}ms size=$sz  $u"
done
