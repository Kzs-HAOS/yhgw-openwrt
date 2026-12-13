#!/usr/bin/env python3
import re

files = [
    "/root/openwrt/package/kernel/rtl8192cd/src/core/8192cd_core_util.h",
    "/root/openwrt/package/kernel/rtl8192cd/src/8192cd_util.c",
]
wback = "dma_cache_wback_inv((unsigned long)bus_to_virt(start-CONFIG_LUNA_SLAVE_PHYMEM_OFFSET), size);"
wback2 = "_dma_cache_wback_inv((unsigned long)bus_to_virt(start-CONFIG_LUNA_SLAVE_PHYMEM_OFFSET), size);"
inv = "_dma_cache_inv((unsigned long)bus_to_virt(start-CONFIG_LUNA_SLAVE_PHYMEM_OFFSET), size);"
newdev = "dma_sync_single_for_device(&priv->pshare->pdev->dev, (dma_addr_t)start, size, DMA_BIDIRECTIONAL);"
newcpu = "dma_sync_single_for_cpu(&priv->pshare->pdev->dev, (dma_addr_t)start, size, DMA_FROM_DEVICE);"

for p in files:
    s = open(p).read()
    before = s
    s = s.replace(wback, newdev)
    s = s.replace(wback2, newdev)
    s = s.replace(inv, newcpu)
    if s != before:
        open(p, "w").write(s)
        print("patched", p)

# nr_free_highpages not exported; no HIGHMEM zone is relevant for this driver
p = "/root/openwrt/package/kernel/rtl8192cd/src/8192cd_util.c"
s = open(p).read()
s = s.replace("freehigh = nr_free_highpages();", "freehigh = 0; /* highmem stats not available to modules */")
open(p, "w").write(s)
print("highpages patched")
