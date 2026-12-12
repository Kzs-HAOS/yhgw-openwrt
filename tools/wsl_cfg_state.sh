#!/bin/bash
cd /root/openwrt || exit 1
echo "== feeds.conf:"; cat feeds.conf 2>/dev/null
echo "== .config head:"; sed -n '1,15p' .config
echo "== target lines:"; grep -E "TARGET_(realtek|mips)|DEVICE" .config | head -12
echo "== git reach:"; timeout 12 git ls-remote https://git.openwrt.org/feed/luci.git HEAD 2>&1 | head -2
