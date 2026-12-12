#!/usr/bin/env bash
set -u
LIST=/tmp/rtl8192cd_files.txt
DEST=/root/openwrt/package/kernel/rtl8192cd/src
ROOT=linux-5.10.x/drivers/net/wireless/realtek/rtl8192cd/
n=0
while read -r rel; do
  rel=${rel#$ROOT}
  out="$DEST/$rel"
  if [ ! -e "$out" ]; then
    mkdir -p "$(dirname "$out")"
    : > "$out"
    n=$((n+1))
  fi
done < "$LIST"
echo "created $n empty placeholder files"
find "$DEST" -type f | wc -l
