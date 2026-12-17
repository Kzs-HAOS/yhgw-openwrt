#!/bin/bash
# Fetch jerrykuku/luci-theme-argon master (v3.2.1) which ships ucode templates
# compatible with the device's new ucode LuCI (commit 7786994).
set -e
WORK=/root/argon_fetch
rm -rf "$WORK"
mkdir -p "$WORK"
cd "$WORK"
echo "=== downloading tarball ==="
timeout 120 curl -fsSL -o argon.tar.gz \
  https://github.com/jerrykuku/luci-theme-argon/archive/refs/heads/master.tar.gz
echo "DL_RC=$? size=$(stat -c %s argon.tar.gz)"
tar xzf argon.tar.gz
SRC=$(find "$WORK" -maxdepth 1 -type d -name 'luci-theme-argon-*' | head -1)
echo "SRC=$SRC"
echo "=== ucode templates ==="
ls -la "$SRC/ucode/template/themes/argon/" | head -20
echo "=== static argon ==="
ls "$SRC/htdocs/luci-static/argon/" | head -20
echo "ARGON_SRC=$SRC" > /root/argon_fetch/path.txt
