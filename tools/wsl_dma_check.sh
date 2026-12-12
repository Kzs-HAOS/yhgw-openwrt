#!/usr/bin/env bash
K=/root/openwrt/build_dir/target-mips_24kc_musl/linux-realtek_rtl960x/linux-6.18.55
echo "=== dma_cache_sync in mips ==="
grep -rn "dma_cache_sync" "$K/arch/mips" | head -10
echo "=== exports in mips dma files ==="
ls "$K/arch/mips/mm/" | grep -i dma
grep -rn "EXPORT_SYMBOL" "$K/arch/mips/mm/"*dma* 2>/dev/null | head -10
echo "=== nr_free_highpages ==="
grep -rn "nr_free_highpages" "$K/include" "$K/mm" 2>/dev/null | head -10
echo "=== exported cache symbols in mips ==="
grep -rn "EXPORT_SYMBOL" "$K/arch/mips/mm/cache.c" 2>/dev/null | head -10
