import io

p = "/root/openwrt/package/network/config/wifi-kzs/files/wifi-kzs.init"
s = io.open(p, encoding="utf-8").read()
old = (
    "\n"
    "\t# Both PHYs report the same efuse MAC. Changing the address is only\n"
    "\t# independent once the netdev has been opened, so do it after \"up\".\n"
    "\t# The 2.4G setter also rewrites the shared default MAC, so set it first\n"
    "\t# and then restore the 5G address, which is per-netdev.\n"
    "\tip link set wlan1 address 00:e0:4c:81:86:87 2>/dev/null\n"
    "\tip link set wlan0 address 00:e0:4c:81:86:86 2>/dev/null\n"
)
assert old in s, "pattern not found"
io.open(p, "w", encoding="utf-8").write(s.replace(old, "\n", 1))
print("removed MAC block")
