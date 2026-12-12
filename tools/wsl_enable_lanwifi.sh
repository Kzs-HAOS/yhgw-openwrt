#!/usr/bin/env bash
set -eu
cd ~/openwrt

CFG=target/linux/realtek/rtl960x/config-6.18
for kv in \
  'CONFIG_NET_DSA=y' \
  'CONFIG_NET_DSA_RTL83XX=y' \
  'CONFIG_NET_DSA_TAG_RTL_OTTO=y' \
  'CONFIG_NET_RTL838X=y' \
  'CONFIG_RTL838X=y'
do
  key=${kv%%=*}
  if grep -q "^${key}=" "$CFG"; then
    sed -i "s|^${key}=.*|${kv}|" "$CFG"
  else
    echo "$kv" >> "$CFG"
  fi
done

for kv in \
  'CONFIG_PACKAGE_kmod-rtw88-8822be=y' \
  'CONFIG_PACKAGE_rtl8822be-firmware=y'
do
  key=${kv%%=*}
  if grep -q "^${key}=" .config; then
    sed -i "s|^${key}=.*|${kv}|" .config
  else
    echo "$kv" >> .config
  fi
done

make defconfig >/dev/null 2>&1
echo '== kernel cfg =='
grep -nE 'NET_DSA|RTL838X|TAG_RTL' "$CFG" | tail -8
echo '== pkg cfg =='
grep -nE 'kmod-rtw88-8822be|rtl8822be-firmware' .config
