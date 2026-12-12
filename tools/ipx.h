/*
 * Minimal replacement for <net/ipx.h>.
 *
 * IPX/AppleTalk support was removed from the mainline kernel (6.13+); the
 * bridge-extension code in the vendor driver only needs the packet layouts
 * to compile.  These legacy protocol paths are never taken for IPv4/IPv6
 * traffic.
 */
#ifndef _NET_IPX_H
#define _NET_IPX_H

#include <linux/types.h>

#define IPX_NODE_LEN	6

struct ipx_address {
	__be32 net;
	__u8   node[IPX_NODE_LEN];
	__be16 sock;
};

#define ipx_socket_size	8
#define ipx_net_size	4
#define ipx_node_size	6

struct ipxhdr {
	__be16			ipx_checksum;
#define	IPX_NO_CHECKSUM	0xFFFF
	__be16			ipx_pktsize;
	__u8			ipx_tctrl;
	__u8			ipx_type;
#define IPX_TYPE_UNKNOWN	0x00
	struct ipx_address	ipx_source;
	struct ipx_address	ipx_dest;
	__u8			ipx_data[0];
} __attribute__((packed));

/* AppleTalk AARP */
struct elapaarp {
	__be16	hw_type;
#define AARP_HW_TYPE_ETHERNET	1
	__be16	pa_type;
#define AARP_PA_TYPE_ETHERNET	1
	__u8	hw_len;
	__u8	pa_len;
	__be16	pa_op;
#define AARP_REQUEST	1
#define AARP_REPLY	2
	__u8	hw_src[IPX_NODE_LEN];
	__be32	pa_src_net;
	__u8	pa_src_node;
	__u8	hw_dst[IPX_NODE_LEN];
	__be32	pa_dst_net;
	__u8	pa_dst_node;
} __attribute__((packed));

#define AARP_PA_ALEN	5

/* AppleTalk DDP */
struct ddpehdr {
	__be32	deh_dnet;
	__be32	deh_snet;
	__be16	deh_len;
	__be16	deh_sum;
	__u8	deh_op;
	__u8	deh_pad;
	__be16	deh_dnode;
	__be16	deh_snode;
	__be16	deh_dsoc;
	__be16	deh_ssoc;
	__u8	ddpe_data[0];
} __attribute__((packed));

#endif /* _NET_IPX_H */
