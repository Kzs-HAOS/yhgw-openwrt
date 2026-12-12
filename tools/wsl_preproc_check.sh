#!/usr/bin/env bash
cd /root/openwrt/build_dir/target-mips_24kc_musl/linux-realtek_rtl960x/rtl8192cd || exit 1
TC=/root/openwrt/staging_dir/toolchain-mips_24kc_gcc-14.4.0_musl/bin
ls "$TC" | head -5
export PATH="$TC:$PATH"
# Use the exact command line captured from kbuild but with -E -dM
K=/root/openwrt/build_dir/target-mips_24kc_musl/linux-realtek_rtl960x/linux-6.18.55
S=/root/openwrt/staging_dir/target-mips_24kc_musl/usr/include
mips-openwrt-linux-musl-gcc -Wp,-MMD,./.preproc.d \
  -I. -I$S/mac80211-backport/uapi -I$S/mac80211-backport -I$S/mac80211/uapi -I$S/mac80211 \
  -include backport/autoconf.h -include backport/backport.h \
  -I$K/arch/mips/include -I$K/arch/mips/include/generated -I$K/include -I$K/arch/mips/include/uapi -I$K/arch/mips/include/generated/uapi -I$K/include/uapi -I$K/include/generated/uapi \
  -include $K/include/linux/compiler-version.h -include $K/include/linux/kconfig.h -include $K/include/linux/compiler_types.h \
  -D__KERNEL__ -Werror -std=gnu11 -fshort-wchar -funsigned-char -fno-common -mabi=32 -G 0 -mno-abicalls -fno-pic -msoft-float -ffreestanding -EB -march=mips32r2 -mtune=4kec \
  -I$K/arch/mips/include/asm/mach-rtl-otto -I$K/arch/mips/include/asm/mach-generic \
  -O2 -DCONFIG_RTL8192CD -DNOT_RTK_BSP -DCONFIG_WIRELESS_LAN_MODULE -DCONFIG_PCI_HCI \
  -DCONFIG_WLAN_HAL_8192EE -DCONFIG_WLAN_HAL_8822BE -DCONFIG_WLAN_HAL -DCONFIG_WLAN_HAL_88XX \
  -DCONFIG_WLAN_MACHAL_API -DCONFIG_RTL_ODM_WLAN_DRIVER -DRTL8192CD_NUM_VWLAN=0 \
  -DCONFIG_RTL_CLIENT_MODE_SUPPORT -DCONFIG_RTL_REPEATER_MODE_SUPPORT -DCONFIG_ENABLE_EFUSE \
  -DCONFIG_SLOT_0_ENABLE_EFUSE -DCONFIG_SLOT_0_TX_BEAMFORMING -DCONFIG_PHY_EAT_40MHZ -DCONFIG_PHY_WLAN_EAT_40MHZ \
  -D_FULLY_WIFI_IGMP_SNOOPING_SUPPORT_ -D_FULLY_WIFI_MLD_SNOOPING_SUPPORT_ \
  -include ./compat_618.h -Wno-incompatible-pointer-types -DCONFIG_RTL_MULTI_WIFI_MODULES -DDM_ODM_SUPPORT_TYPE=0x01 \
  -I. -I./phydm -I./WlanHAL/ -I./WlanHAL/Include -I./WlanHAL/HalHeader -I./core/WlanHAL \
  -I./WlanHAL/RTL88XX -I./WlanHAL/HalMac88XX -I./core/WlanHAL/RTL88XX \
  -I./WlanHAL/RTL88XX/RTL8192E/RTL8192EE -I./WlanHAL/RTL88XX/RTL8192E -I./WlanHAL/RTL88XX/RTL8822B \
  -fsigned-char -DMODULE -E -dM 8192cd_osdep.c > /tmp/macros.txt 2>/tmp/preproc.err
echo "rc=$?"
grep -E '^#define (IS_RTL8822B_SERIES|HAL_CODE_BASE|RTL8822B|RTL8822BE|CODEBASE5)' /tmp/macros.txt | head
head -5 /tmp/preproc.err
