#!/usr/bin/env bash
BASE="https://gh-proxy.com/https://raw.githubusercontent.com/jameywine/GPL-for-GP3000/main/linux-5.10.x/drivers/net/wireless/realtek/rtl8192cd"
mkdir -p /root/gpl_src/8192cd
cd /root/gpl_src/8192cd || exit 1
for f in Makefile Kconfig config.mk Makefile.build Config.in Makefile_nrs; do
  curl -sL --max-time 180 -o "$f" "$BASE/$f"
  echo "$f $(wc -c < "$f")"
done
head -60 Makefile
