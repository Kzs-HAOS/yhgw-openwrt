#!/usr/bin/env bash
# Retry missing driver files via alternate proxies
set -u
LIST=/tmp/rtl8192cd_files.txt
DEST=/root/gpl_src/rtl8192cd
ROOT=linux-5.10.x/drivers/net/wireless/realtek/rtl8192cd
BASES=(
 "https://raw.githack.com/jameywine/GPL-for-GP3000/main"
 "https://gh-proxy.com/https://raw.githubusercontent.com/jameywine/GPL-for-GP3000/main"
)
missing=$(while read -r rel; do
  out="$DEST/$rel"
  if [ ! -s "$out" ] || [ "$(head -c 1 "$out" 2>/dev/null)" = "<" ]; then echo "$rel"; fi
done < "$LIST")
echo "missing: $(echo "$missing" | grep -c .)"
[ -z "$missing" ] && exit 0
i=0
while read -r rel; do
  [ -z "$rel" ] && continue
  base=${BASES[$((i % 2))]}
  i=$((i+1))
  out="$DEST/$rel"
  mkdir -p "$(dirname "$out")"
  for try in 1 2 3; do
    curl -sfL --retry 2 --max-time 120 -o "$out.tmp" "$base/$rel" && \
      [ -s "$out.tmp" ] && [ "$(head -c 1 "$out.tmp")" != "<" ] && mv "$out.tmp" "$out" && break
    rm -f "$out.tmp"
    sleep 1
  done
  [ -s "$out" ] && [ "$(head -c 1 "$out")" != "<" ] && echo "OK $rel" || echo "FAIL $rel"
done <<< "$missing"
echo "final count: $(find "$DEST" -type f | wc -l)"
