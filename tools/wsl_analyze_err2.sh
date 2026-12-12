#!/usr/bin/env bash
echo "=== unique errors ==="
grep -o "[^ ]*: error: .*" /tmp/rtl_build2.log | sed 's/.*error: //' | sort | uniq -c | sort -rn | head -40
echo "=== first error contexts ==="
grep -n "error:" /tmp/rtl_build2.log | head -5
echo "=== dma_cache_wback_inv availability ==="
grep -rn "dma_cache_wback_inv\|dma_cache_inv" /root/openwrt/build_dir/target-mips_24kc_musl/linux-realtek_rtl960x/linux-6.18.55/arch/mips/include/asm/cacheflush.h | head
echo "=== CPHYSADDR ==="
grep -rn "CPHYSADDR" /root/openwrt/build_dir/target-mips_24kc_musl/linux-realtek_rtl960x/linux-6.18.55/arch/mips/include/asm/io.h | head
echo "=== pci_* legacy usage counts ==="
cd /root/openwrt/package/kernel/rtl8192cd/src
for s in pci_map_single pci_unmap_single pci_dma_sync_single_for_cpu pci_dma_sync_single_for_device pci_alloc_consistent pci_free_consistent pci_set_dma_mask pci_set_consistent_dma_mask virt_to_bus bus_to_virt PCI_DMA_FROMDEVICE PCI_DMA_TODEVICE; do echo "$s $(grep -r "$s" --include='*.c' --include='*.h' . | wc -l)"; done
