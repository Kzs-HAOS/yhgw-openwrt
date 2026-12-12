#!/usr/bin/env bash
set -eu
D=/root/openwrt/package/kernel/rtl8192cd/src
find "$D" \( -name '*.c' -o -name '*.h' \) -print0 | xargs -0 sed -i -E 's/\bLED_ON\b/RTK_LED_ON/g; s/\bLED_OFF\b/RTK_LED_OFF/g'
grep -rn 'RTK_LED_ON\|RTK_LED_OFF' "$D/8192cd_cfg.h" | head -4
grep -rwn 'LED_ON\b\|LED_OFF\b' "$D" --include='*.c' --include='*.h' | head -3
echo done
