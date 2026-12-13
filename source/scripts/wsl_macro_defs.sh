#!/usr/bin/env bash
echo "=== CPTCFG_CFG80211_MODULE ==="
grep -n 'CPTCFG_CFG80211_MODULE' /tmp/macros.txt | head
echo "=== HAL_CODE_BASE define ==="
grep -n '^#define HAL_CODE_BASE' /tmp/macros.txt
echo "=== CODEBASE defines ==="
grep -n '^#define CODEBASE[0-9]' /tmp/macros.txt
echo "=== IS_RTL8822B_SERIES ==="
grep -n '^#define IS_RTL8822B_SERIES' /tmp/macros.txt
echo "=== Hal8822BCfg in macros? ==="
grep -c 'DESC_DMA_RXSIZE_PAGE_8822B' /tmp/macros.txt
grep -rn 'define DESC_DMA_RXSIZE_PAGE_8822B' /root/openwrt/package/kernel/rtl8192cd/src --include='*.h' | head -3
