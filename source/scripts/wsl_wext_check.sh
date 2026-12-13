#!/usr/bin/env bash
K=/root/openwrt/build_dir/target-mips_24kc_musl/linux-realtek_rtl960x/linux-6.18.55
echo "=== WIRELESS_EXT / CFG80211_WEXT in Kconfig ==="
grep -rn "config WIRELESS_EXT\|config CFG80211_WEXT\|config WEXT" "$K/net/wireless/Kconfig" "$K/net/Kconfig" "$K/drivers/net/wireless/Kconfig" 2>/dev/null | head
echo "=== wireless_handlers in netdevice.h ==="
grep -n "wireless_handlers" "$K/include/linux/netdevice.h" | head
echo "=== WIRELESS_EXT in generated autoconf ==="
grep -rn "CONFIG_WIRELESS_EXT\|CONFIG_CFG80211_WEXT" "$K/include/generated/autoconf.h" 2>/dev/null | head
echo "=== backports autoconf wireless ext ==="
grep -n "WIRELESS_EXT\|CFG80211_WEXT" /root/openwrt/staging_dir/target-mips_24kc_musl/usr/include/mac80211-backport/backport/autoconf.h | head
