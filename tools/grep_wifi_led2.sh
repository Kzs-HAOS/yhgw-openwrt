#!/bin/bash
D=/root/gpl_src/rtl8192cd/linux-5.10.x/drivers/net/wireless/realtek/rtl8192cd
ls "$D" | grep -i led
echo '=== led file content (gpio parts) ==='
for f in "$D"/*led*.c "$D"/*led*.h; do
  [ -f "$f" ] || continue
  echo "--- $f"
  grep -nE 'gpio|GPIO|rtk_|pin' "$f" | head -30
done
