#!/usr/bin/env bash
set -eu
D=/root/openwrt/package/kernel/rtl8192cd/src
# 1) chip selection
sed -i 's/^CONFIG_RTL_92E_SUPPORT :=n/CONFIG_RTL_92E_SUPPORT :=y/' "$D/config.mk"
sed -i 's/^CONFIG_RTL_92F_SUPPORT :=y/CONFIG_RTL_92F_SUPPORT :=n/' "$D/config.mk"
sed -i 's/^CONFIG_RTL_8822_SUPPORT :=n/CONFIG_RTL_8822_SUPPORT :=y/' "$D/config.mk"
# 2) reduce initial risk: disable WPS internal stack and WPA3/11w stack
sed -i 's/^CONFIG_RTL_WPS2_SUPPORT :=y/CONFIG_RTL_WPS2_SUPPORT :=n/' "$D/config.mk"
sed -i 's/^CONFIG_RTL_11W_SUPPORT:=y/CONFIG_RTL_11W_SUPPORT:=n/' "$D/config.mk"
# 3) include config.mk from driver Makefile
grep -q 'include $(src)/config.mk' "$D/Makefile" || sed -i '14a -include $(src)/config.mk' "$D/Makefile"
sed -n '10,18p' "$D/Makefile"
grep -n 'VAR.*SUPPORT\|CONFIG_RTL_8822' "$D/config.mk" | head -8
