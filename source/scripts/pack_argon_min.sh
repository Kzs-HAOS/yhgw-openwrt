#!/bin/bash
# Pack the render-essential parts of jerrykuku Argon v3.2.1 for the device's
# ucode LuCI. Excludes rpcd argons, argon-config app and network wallpaper deps
# (wget-ssl/flock/coreutils) that could break the panel; keeps pure theme rendering.
set -e
S=/root/argon_fetch/luci-theme-argon-master
STAGE=/root/argon_pkg
OUT=/mnt/c/Users/Km070/WorkBuddy/temp_20261204_01/build/out/luci-pkgs
rm -rf "$STAGE" && mkdir -p "$STAGE"

# 1) static theme assets -> /www/luci-static/argon
mkdir -p "$STAGE/www/luci-static/argon"
cp -a "$S/htdocs/luci-static/argon/." "$STAGE/www/luci-static/argon/"

# 2) extra resource JS (menu renderer + appearance/compat/graphs) -> /www/luci-static/resources
mkdir -p "$STAGE/www/luci-static/resources"
for f in menu-argon.js argon-appearance.js argon-compat.js argon-graphs.js argon-overview.js; do
    [ -f "$S/htdocs/luci-static/resources/$f" ] && cp -f "$S/htdocs/luci-static/resources/$f" "$STAGE/www/luci-static/resources/"
done
# resources/argon/* and argon-config/* svg assets
[ -d "$S/htdocs/luci-static/resources/argon" ] && cp -a "$S/htdocs/luci-static/resources/argon" "$STAGE/www/luci-static/resources/"
[ -d "$S/htdocs/luci-static/resources/argon-config" ] && cp -a "$S/htdocs/luci-static/resources/argon-config" "$STAGE/www/luci-static/resources/"
[ -f "$S/htdocs/luci-static/resources/view/argon-config.js" ] && mkdir -p "$STAGE/www/luci-static/resources/view" && cp -f "$S/htdocs/luci-static/resources/view/argon-config.js" "$STAGE/www/luci-static/resources/view/"

# 3) ucode theme templates -> /usr/share/ucode/luci/template/themes/argon
mkdir -p "$STAGE/usr/share/ucode/luci/template/themes/argon"
cp -a "$S/ucode/template/themes/argon/." "$STAGE/usr/share/ucode/luci/template/themes/argon/"

# 4) companion ucode modules -> /usr/share/ucode/luci
mkdir -p "$STAGE/usr/share/ucode/luci"
cp -f "$S/root/usr/share/ucode/luci/argon-palette.uc" "$STAGE/usr/share/ucode/luci/"
cp -f "$S/root/usr/share/ucode/luci/argon-branding.uc" "$STAGE/usr/share/ucode/luci/"

# 5) menu definition + ACL so "Appearance" shows up
mkdir -p "$STAGE/usr/share/luci/menu.d" "$STAGE/usr/share/rpcd/acl.d"
[ -f "$S/root/usr/share/luci/menu.d/luci-app-argon-config.json" ] && cp -f "$S/root/usr/share/luci/menu.d/luci-app-argon-config.json" "$STAGE/usr/share/luci/menu.d/"
[ -f "$S/root/usr/share/rpcd/acl.d/luci-theme-argon.json" ] && cp -f "$S/root/usr/share/rpcd/acl.d/luci-theme-argon.json" "$STAGE/usr/share/rpcd/acl.d/"

# 6) default config (empty-ish, safe)
mkdir -p "$STAGE/etc/config"
cp -f "$S/root/etc/config/argon" "$STAGE/etc/config/argon"

echo "=== staged tree ==="
find "$STAGE" -type f | wc -l
du -sh "$STAGE"
echo "=== top dirs ==="
find "$STAGE" -maxdepth 3 -type d | sort

cd "$STAGE"
tar czf "$OUT/argon_theme.tar.gz" .
echo "=== package ==="
ls -l "$OUT/argon_theme.tar.gz"
md5sum "$OUT/argon_theme.tar.gz"
