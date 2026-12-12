#!/usr/bin/env python3
P = "/root/openwrt/package/kernel/rtl8192cd/src/8192cd_osdep.c"
s = open(P).read()
repl = {
    "memcpy(priv->dev->dev_addr, macAddr, MACADDRLEN);": "eth_hw_addr_set(priv->dev, macAddr);",
    "memcpy(priv->dev->dev_addr, p, 6);": "eth_hw_addr_set(priv->dev, p);",
    "memcpy(priv->mesh_dev->dev_addr, p, 6);": "eth_hw_addr_set(priv->mesh_dev, p);",
    "memcpy(dev->dev_addr, rtk->vap_mac[vap_idx], 6);": "eth_hw_addr_set(dev, rtk->vap_mac[vap_idx]);",
}
for k, v in repl.items():
    c = s.count(k)
    s = s.replace(k, v)
    print(c, k)
open(P, "w").write(s)
