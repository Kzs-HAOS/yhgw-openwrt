#!/usr/bin/env bash
# Download vendor rtl8192cd tree via raw proxies (per-file GET, parallel)
# usage: wsl_dl_8192cd.sh [base_url]
set -u
LIST=/tmp/gpl_files.txt
DEST=/root/gpl_src/rtl8192cd
ROOT=linux-5.10.x/drivers/net/wireless/realtek/rtl8192cd
BASE="${1:-https://gh-proxy.com/https://raw.githubusercontent.com/jameywine/GPL-for-GP3000/main}"
mkdir -p "$DEST"
grep "$ROOT/" "$LIST" > /tmp/rtl8192cd_files.txt

fetch_one() {
  rel="$1"
  out="$DEST/$rel"
  if [ -s "$out" ]; then
    first=$(head -c 1 "$out" 2>/dev/null)
    if [ "$first" != "<" ]; then exit 0; fi
  fi
  mkdir -p "$(dirname "$out")"
  part="$out.part.$$"
  curl -sfL --retry 3 --retry-delay 1 --max-time 180 -o "$part" "$BASE/$rel"
  rc=$?
  if [ $rc -eq 0 ] && [ -s "$part" ] && [ "$(head -c 1 "$part")" != "<" ]; then
    mv "$part" "$out"
  else
    rm -f "$part"
    echo "FAIL $rel rc=$rc"
  fi
}
export -f fetch_one
export DEST BASE
xargs -a /tmp/rtl8192cd_files.txt -P 24 -I {} bash -c 'fetch_one "$@"' _ {} > /tmp/ghdl_$$.log 2>&1
echo "downloaded: $(find "$DEST" -type f | wc -l)"
echo "total size: $(du -sh "$DEST" | cut -f1)"
echo "fails: $(grep -c FAIL /tmp/ghdl_$$.log)"
grep FAIL /tmp/ghdl_$$.log | head -20
