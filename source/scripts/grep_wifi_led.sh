#!/bin/bash
# 在厂商 WiFi 驱动源码中查找 LED/GPIO 相关代码
D=/root/gpl_src/rtl8192cd
grep -rniE 'led|gpio' "$D" --include=*.c --include=*.h | grep -viE 'leds?[0-9]*\s*=|table' | head -40
echo '=== 8192cd dir ==='
ls "$D" | head -20
