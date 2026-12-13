#!/usr/bin/env bash
URL="https://cdn.jsdelivr.net/gh/jameywine/GPL-for-GP3000@main/linux-5.10.x/drivers/net/wireless/realtek/rtl8192cd/Makefile"
curl -sL --max-time 60 -o /tmp/js_mk "$URL"
echo "size=$(wc -c < /tmp/js_mk)"
head -3 /tmp/js_mk
