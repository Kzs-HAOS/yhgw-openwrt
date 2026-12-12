#!/bin/bash
S=/root/openwrt/package/kernel/rtl8192cd/src
sed -n '840,905p' "$S/Makefile"
echo ==== find bin
find "$S" -iname '*8822*' | head -n 20
