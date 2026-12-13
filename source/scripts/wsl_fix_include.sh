#!/usr/bin/env bash
set -eu
D=/root/openwrt/package/kernel/rtl8192cd/src
# remove the misplaced include line (inserted inside the ifeq block)
sed -i '/^-include \$(src)\/config.mk$/d' "$D/Makefile"
# insert after the "endif" that closes the BACKPORT_DIR block (first standalone endif after line 10)
awk '
NR==1,/-include \$\(src\)\/config_8192cd_ax1500/ {print; next}
{ if (!done && $0 == "endif") { print; print ""; print "# OpenWrt package config"; print "-include $(src)/config.mk"; done=1; next } print }
' "$D/Makefile" > "$D/Makefile.new"
mv "$D/Makefile.new" "$D/Makefile"
sed -n '8,24p' "$D/Makefile"
