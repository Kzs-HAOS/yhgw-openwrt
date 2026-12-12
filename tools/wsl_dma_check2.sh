#!/usr/bin/env bash
K=/root/openwrt/build_dir/target-mips_24kc_musl/linux-realtek_rtl960x/linux-6.18.55
echo "=== dma-noncoherent exports/functions ==="
grep -n "EXPORT_SYMBOL\|^void \|^static.*sync_dma\|arch_sync_dma" "$K/arch/mips/mm/dma-noncoherent.c" | head -40
echo "=== HIGHMEM config ==="
grep -n "CONFIG_HIGHMEM\|CONFIG_ZONE_DMA" "$K/.config"
echo "=== cache.h dma_cache macros ==="
grep -n "dma_cache" "$K/arch/mips/include/asm/cacheflush.h" "$K/arch/mips/include/asm/dma.h" 2>/dev/null | head -10
