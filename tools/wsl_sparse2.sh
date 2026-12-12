#!/usr/bin/env bash
set -x
cd /root/gpl3000 || exit 1
git sparse-checkout list
git ls-tree HEAD linux-5.10.x/drivers/net/wireless/realtek/ | grep -i 8192cd
git ls-files -v | grep 8192cd | head -3
git ls-files | wc -l
ls linux-5.10.x/drivers/net/wireless/realtek/ 2>&1 | head
echo "=== try checkout path ==="
timeout 900 git checkout HEAD -- linux-5.10.x/drivers/net/wireless/realtek/rtl8192cd 2>&1
echo "RC2=$?"
ls linux-5.10.x/drivers/net/wireless/realtek/rtl8192cd 2>&1 | wc -l
