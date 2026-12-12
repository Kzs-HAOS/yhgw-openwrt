#!/usr/bin/env bash
C=/root/openwrt/build_dir/target-mips_24kc_musl/linux-realtek_rtl960x/linux-6.18.55/.config
echo "=== kernel config ==="
grep -E "CONFIG_WERROR|CONFIG_CFG80211|CONFIG_WIRELESS_EXT|CONFIG_WEXT|CONFIG_PCI=|CONFIG_NET_PCI|CONFIG_MODULE_SIG|CONFIG_MODVERSIONS" "$C"
echo "=== EXTRA_CFLAGS in kbuild ==="
grep -rn "EXTRA_CFLAGS" /root/openwrt/build_dir/target-mips_24kc_musl/linux-realtek_rtl960x/linux-6.18.55/scripts/Makefile.lib /root/openwrt/build_dir/target-mips_24kc_musl/linux-realtek_rtl960x/linux-6.18.55/scripts/Makefile.build 2>/dev/null | head
echo "=== build dir backports exists ==="
ls -d /root/openwrt/build_dir/target-mips_24kc_musl/linux-realtek_rtl960x/mac80211-regular/backports-7.2
