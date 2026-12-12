#!/usr/bin/env bash
cd /root/gpl3000 || exit 1
git ls-tree -l HEAD linux-5.10.x/drivers/net/wireless/realtek/rtl8192cd/WlanHAL/RTL88XX/ | head -40
