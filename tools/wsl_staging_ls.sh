#!/usr/bin/env bash
S=/root/openwrt/staging_dir/target-mips_24kc_musl/usr/include
echo "=== find cfg80211.h in staging ==="
find "$S" -maxdepth 5 -name 'cfg80211.h' 2>/dev/null | head
echo "=== mac80211-backport/net ==="
ls "$S/mac80211-backport/net" 2>/dev/null | head
echo "=== mac80211-backport/linux (first) ==="
ls "$S/mac80211-backport/linux" 2>/dev/null | head
echo "=== mac80211 dir ==="
ls "$S/mac80211" 2>/dev/null | head
echo "=== backport dir ==="
ls "$S/mac80211-backport/backport" 2>/dev/null | head
