#!/usr/bin/env bash
set -u
cd ~/openwrt || exit 1
echo '== target/profile config =='
grep -E '^CONFIG_TARGET_(PROFILE|BOARD|SUBTARGET|DEVICE|realtek|MULTI)' .config | head -20
echo '== available profiles =='
grep -n 'youhua\|bt-pon' target/linux/realtek/image/rtl960x.mk
