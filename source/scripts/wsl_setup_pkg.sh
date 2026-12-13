#!/usr/bin/env bash
set -eu
SRC=/root/gpl_src/rtl8192cd/linux-5.10.x/drivers/net/wireless/realtek/rtl8192cd
PKG=/root/openwrt/package/kernel/rtl8192cd
rm -rf "$PKG/src"
mkdir -p "$PKG/src"
cp -a "$SRC/." "$PKG/src/"
# EXTRA_CFLAGS is no longer honored by modern kbuild -> ccflags-y
find "$PKG/src" -name Makefile -o -name 'Makefile.*' -o -name '*.mk' | while read -r f; do
  sed -i -E 's/(^[[:space:]]*)EXTRA_CFLAGS[[:space:]]*\+/\1ccflags-y +/' "$f"
done
grep -n "ccflags-y" "$PKG/src/Makefile" | head -5
echo "files: $(find "$PKG/src" -type f | wc -l) size: $(du -sh "$PKG/src" | cut -f1)"
