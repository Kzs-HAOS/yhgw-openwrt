#!/bin/bash
P=/root/openwrt/package/kernel/rtl8192cd
echo '=== files'; ls "$P"
echo '=== Makefile'; cat "$P/Makefile" | head -80
