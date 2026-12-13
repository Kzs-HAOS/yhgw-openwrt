#!/bin/bash
P=/root/openwrt/package/network/config/wifi-kzs
find "$P" -type f | head -20
echo '=== init ==='
cat "$P/files/wifi-kzs.init"
echo '=== Makefile ==='
cat "$P/Makefile"
