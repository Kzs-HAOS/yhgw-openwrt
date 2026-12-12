#!/usr/bin/env python3
P = "/root/openwrt/package/kernel/rtl8192cd/src/8192cd_osdep.c"
s = open(P).read()

# 1) UNIVERSAL_REPEATER block
old1 = """			priv->dev = dev;
			memcpy(dev->dev_addr, GET_ROOT(priv)->pmib->dot11Bss.bssid, 6);
			dev->dev_addr[4] = dev->dev_addr[4] + 1;
			memcpy(GET_MY_HWADDR, dev->dev_addr, 6);"""
new1 = """			priv->dev = dev;
			{
				u8 addr[6];
				ether_addr_copy(addr, GET_ROOT(priv)->pmib->dot11Bss.bssid);
				addr[4] = addr[4] + 1;
				eth_hw_addr_set(dev, addr);
			}
			memcpy(GET_MY_HWADDR, dev->dev_addr, 6);"""
if old1 in s:
    s = s.replace(old1, new1, 1)
    print("patched repeater block")

# 2) VAP block
old2 = """			memcpy(dev->dev_addr, GET_ROOT(priv)->pmib->dot11Bss.bssid, 6);
			dev->dev_addr[5] = dev->dev_addr[5] + vap_idx + 1;"""
new2 = """			{
				u8 addr[6];
				ether_addr_copy(addr, GET_ROOT(priv)->pmib->dot11Bss.bssid);
				addr[5] = addr[5] + vap_idx + 1;
				eth_hw_addr_set(dev, addr);
			}"""
if old2 in s:
    s = s.replace(old2, new2, 1)
    print("patched vap block")

# 3) pseudo device loops
old3 = """	p = ((struct sockaddr *)addr)->sa_data;
 	local_irq_save(flags);
	for (i = 0; i<MACADDRLEN; ++i) {
		dev->dev_addr[i] = p[i];
	}
	local_irq_restore(flags);"""
new3 = """	p = ((struct sockaddr *)addr)->sa_data;
 	local_irq_save(flags);
	eth_hw_addr_set(dev, p);
	local_irq_restore(flags);"""
cnt = s.count(old3)
s = s.replace(old3, new3)
print("patched", cnt, "pseudo loops")

open(P, "w").write(s)
print("remaining dev_addr writes:", s.count("dev->dev_addr["))
