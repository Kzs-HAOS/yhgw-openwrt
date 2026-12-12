/*
 * Compatibility shims for building the Realtek rtl8192cd vendor driver
 * against Linux 6.18 (OpenWrt backports 7.2 cfg80211).
 *
 * - pci_* DMA API and PCI_DMA_* direction constants were removed in 6.13
 * - virt_to_bus()/bus_to_virt() were removed in 6.13
 * - legacy timer API renames are handled in osdep_service.h
 */
#ifndef RTL8192CD_COMPAT_618_H
#define RTL8192CD_COMPAT_618_H

#include <linux/version.h>
#include <linux/pci.h>
#include <linux/dma-mapping.h>
#include <asm/addrspace.h>

#include <linux/printk.h>
#include <linux/proc_fs.h>

/* procfs private-data helper was renamed in 6.8 */
#ifndef PDE_DATA
static inline void *PDE_DATA(const struct inode *inode)
{
	return pde_data(inode);
}
#endif

#if LINUX_VERSION_CODE >= KERNEL_VERSION(6, 13, 0)

#ifndef PCI_DMA_TODEVICE
#define PCI_DMA_TODEVICE	DMA_TO_DEVICE
#endif
#ifndef PCI_DMA_FROMDEVICE
#define PCI_DMA_FROMDEVICE	DMA_FROM_DEVICE
#endif
#ifndef PCI_DMA_BIDIRECTIONAL
#define PCI_DMA_BIDIRECTIONAL	DMA_BIDIRECTIONAL
#endif

#ifndef pci_map_single
#define pci_map_single(pdev, ptr, size, dir) \
	dma_map_single(&(pdev)->dev, (ptr), (size), (dir))
#endif
#ifndef pci_unmap_single
#define pci_unmap_single(pdev, addr, size, dir) \
	dma_unmap_single(&(pdev)->dev, (addr), (size), (dir))
#endif
#ifndef pci_dma_sync_single_for_cpu
#define pci_dma_sync_single_for_cpu(pdev, addr, size, dir) \
	dma_sync_single_for_cpu(&(pdev)->dev, (addr), (size), (dir))
#endif
#ifndef pci_dma_sync_single_for_device
#define pci_dma_sync_single_for_device(pdev, addr, size, dir) \
	dma_sync_single_for_device(&(pdev)->dev, (addr), (size), (dir))
#endif
#ifndef pci_alloc_consistent
#define pci_alloc_consistent(pdev, size, dma_handle) \
	dma_alloc_coherent(&(pdev)->dev, (size), (dma_handle), GFP_ATOMIC)
#endif
#ifndef pci_free_consistent
#define pci_free_consistent(pdev, size, cpu_addr, dma_handle) \
	dma_free_coherent(&(pdev)->dev, (size), (cpu_addr), (dma_handle))
#endif

#endif /* >= 6.13 */

#ifndef virt_to_bus
#define virt_to_bus(addr)	((dma_addr_t)CPHYSADDR(addr))
#endif
#ifndef bus_to_virt
#define bus_to_virt(addr)	phys_to_virt((phys_addr_t)(addr))
#endif

/* 6.18 dropped the public prototype of dev_change_name(); the symbol is
 * exported again by target/linux/realtek/patches-6.18/823-export-dev-change-name.patch */
#include <linux/netdevice.h>
extern int dev_change_name(struct net_device *dev, const char *newname);

#endif /* RTL8192CD_COMPAT_618_H */
