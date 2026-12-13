#!/usr/bin/env bash
cd /root/openwrt/build_dir/target-mips_24kc_musl/linux-realtek_rtl960x/rtl8192cd || exit 1
TC=/root/openwrt/staging_dir/toolchain-mips_24kc_gcc-14.4.0_musl/bin
export PATH="$TC:$PATH"
K=/root/openwrt/build_dir/target-mips_24kc_musl/linux-realtek_rtl960x/linux-6.18.55
S=/root/openwrt/staging_dir/target-mips_24kc_musl/usr/include
cat > /tmp/t.c <<'EOF'
#include "WlanHAL/HalPrecomp.h"
#if IS_RTL8822B_SERIES
#error "SERIES_TRUE"
#else
#error "SERIES_FALSE"
#endif
EOF
mips-openwrt-linux-musl-gcc -I. -I$S/mac80211-backport/uapi -I$S/mac80211-backport -I$S/mac80211/uapi -I$S/mac80211 \
  -include backport/autoconf.h -include backport/backport.h \
  -I$K/include -I$K/arch/mips/include -I$K/arch/mips/include/generated -I$K/include/uapi -I$K/include/generated/uapi \
  -include $K/include/linux/kconfig.h -include $K/include/linux/compiler_types.h -D__KERNEL__ \
  -DCONFIG_RTL8192CD -DCONFIG_WIRELESS_LAN_MODULE -DCONFIG_PCI_HCI -DCONFIG_WLAN_HAL_8192EE -DCONFIG_WLAN_HAL_8822BE \
  -DCONFIG_WLAN_HAL -DCONFIG_WLAN_HAL_88XX -DCONFIG_WLAN_MACHAL_API -DCONFIG_RTL_ODM_WLAN_DRIVER \
  -DCONFIG_RTL_CLIENT_MODE_SUPPORT -DCONFIG_RTL_REPEATER_MODE_SUPPORT -DCONFIG_ENABLE_EFUSE \
  -I. -I./phydm -I./WlanHAL/ -I./WlanHAL/Include -I./WlanHAL/HalHeader -I./core/WlanHAL -I./WlanHAL/RTL88XX \
  -I./WlanHAL/HalMac88XX -I./core/WlanHAL/RTL88XX -I./WlanHAL/RTL88XX/RTL8192E/RTL8192EE -I./WlanHAL/RTL88XX/RTL8192E -I./WlanHAL/RTL88XX/RTL8822B \
  -include ./compat_618.h -E /tmp/t.c 2>&1 | grep -E 'error|DESC_DMA_RXSIZE' | head -5
echo "=== also check macro value ==="
mips-openwrt-linux-musl-gcc -I. -I$S/mac80211-backport -include backport/autoconf.h -include backport/backport.h \
  -I$K/include -I$K/arch/mips/include -I$K/arch/mips/include/generated -D__KERNEL__ \
  -DCONFIG_RTL8192CD -DCONFIG_WIRELESS_LAN_MODULE -DCONFIG_PCI_HCI -DCONFIG_WLAN_HAL_8192EE -DCONFIG_WLAN_HAL_8822BE \
  -DCONFIG_WLAN_HAL -DCONFIG_WLAN_HAL_88XX -I. -I./WlanHAL/ -I./WlanHAL/Include -I./core/WlanHAL -I./WlanHAL/RTL88XX -I./WlanHAL/RTL88XX/RTL8192E -I./WlanHAL/RTL88XX/RTL8822B \
  -dM -E -include "WlanHAL/HalPrecomp.h" /dev/null 2>/dev/null | grep -E 'HAL_CODE_BASE|DESC_DMA_RXSIZE_PAGE_8822B' | head -5
