#!/usr/bin/env bash
cd /root/openwrt || exit 1
export PATH=/root/openwrt/staging_dir/host/bin:/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin
K=/root/openwrt/build_dir/target-mips_24kc_musl/linux-realtek_rtl960x/linux-6.18.55
M=/root/openwrt/build_dir/target-mips_24kc_musl/linux-realtek_rtl960x/rtl8192cd
S=/root/openwrt/staging_dir/target-mips_24kc_musl/usr/include
NOSTDINC="-I$M -I$S/mac80211-backport/uapi -I$S/mac80211-backport -I$S/mac80211/uapi -I$S/mac80211 -include backport/autoconf.h -include backport/backport.h"
make -C "$K" M="$M" ARCH=mips CROSS_COMPILE=mips-openwrt-linux-musl- \
  KCFLAGS="-Wno-error" NOSTDINC_FLAGS="$NOSTDINC" CONFIG_CFG80211=m \
  V=1 8192cd_osdep.o 2>&1 | head -40
