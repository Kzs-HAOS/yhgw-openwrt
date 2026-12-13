#!/bin/bash
set -u
OUT=/root/gpl_src
BASE=https://gh-proxy.com/https://raw.githubusercontent.com/jameywine/GPL-for-GP3000/main
mkdir -p "$OUT"
fetch() {
  local p="$1"
  local name
  name=$(basename "$p")
  curl -L --max-time 90 -sS -o "$OUT/$name" "$BASE/$p" || echo "FAIL $p"
  echo "$(stat -c%s "$OUT/$name" 2>/dev/null) $name"
}
fetch linux-5.10.x/arch/mips/boot/dts/realtek/rtl9607c_soc.dtsi
fetch linux-5.10.x/arch/mips/boot/dts/realtek/rtl9607c_engboard.dts
fetch linux-5.10.x/drivers/net/ethernet/realtek/rtl86900/nicDriver/re8686_rtl9607c.c
fetch linux-5.10.x/drivers/net/ethernet/realtek/rtl86900/nicDriver/re8686_rtl9607c.h
ls -l "$OUT"
