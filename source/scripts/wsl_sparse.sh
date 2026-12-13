#!/usr/bin/env bash
set -x
cd /root/gpl3000 || exit 1
git sparse-checkout init --cone 2>&1
git sparse-checkout set linux-5.10.x/drivers/net/wireless/realtek/rtl8192cd 2>&1
echo "RC=$?"
git status --short 2>&1 | head -5
ls /root/gpl3000/linux-5.10.x/drivers/net/wireless/realtek/rtl8192cd 2>&1 | wc -l
