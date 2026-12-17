#!/bin/sh
# Build Simplified Chinese .lmo catalogs from the SAME luci feed commit (7786994)
# that produced the device firmware. Output dir mirrors official luci-i18n-*-zh-cn packages.
set -e
FEED=/root/openwrt/feeds/luci
PO2LMO=/root/openwrt/feeds/luci/modules/luci-base/src/po2lmo
OUT=/root/zhcn_lmo
rm -rf "$OUT"
mkdir -p "$OUT/i18n"
cnt=0
# Compile every zh_Hans/*.po found in the feed into <basename>.zh-cn.lmo
for po in $(find "$FEED" -path '*/po/zh_Hans/*.po' 2>/dev/null); do
    base=$(basename "$po" .po)
    out="$OUT/i18n/$base.zh-cn.lmo"
    if "$PO2LMO" "$po" "$out" 2>/dev/null; then
        cnt=$((cnt+1))
    fi
done
echo "COMPILED_LMO=$cnt"
ls -la "$OUT/i18n" | head -40
du -sh "$OUT"
# uci-defaults to register Simplified Chinese, matching official package behaviour
cat > "$OUT/uci-defaults-luci-i18n-zh-cn" <<'EOF'
uci set luci.languages.zh_cn='简体中文 (Simplified Chinese)'
ucI set luci.main.lang='zh-cn'
uci commit luci
EOF
# fix intentional typo guard
sed -i 's/^ucI /uci /' "$OUT/uci-defaults-luci-i18n-zh-cn"
echo "=== defaults ==="
cat "$OUT/uci-defaults-luci-i18n-zh-cn"
