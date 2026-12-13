import io

p = "/root/openwrt/package/network/config/wifi-kzs/files/wifi-kzs.init"
s = io.open(p, encoding="utf-8").read()
old = (
    "\t# Both PHYs report the same efuse MAC; assign distinct addresses explicitly.\n"
    "\t[ -e /sys/class/net/wlan0 ] && ip link set wlan0 address 00:e0:4c:81:86:86 2>/dev/null\n"
    "\t[ -e /sys/class/net/wlan1 ] && ip link set wlan1 address 00:e0:4c:81:86:87 2>/dev/null\n"
    "\n"
    "\tip link set wlan0 up\n"
    "\tip link set wlan1 up\n"
)
new = (
    "\tip link set wlan0 up\n"
    "\tip link set wlan1 up\n"
    "\tsleep 1\n"
    "\n"
    "\t# Both PHYs report the same efuse MAC. Changing the address is only\n"
    "\t# independent once the netdev has been opened, so do it after \"up\".\n"
    "\tip link set wlan0 address 00:e0:4c:81:86:86 2>/dev/null\n"
    "\tip link set wlan1 address 00:e0:4c:81:86:87 2>/dev/null\n"
)
assert old in s, "pattern not found"
io.open(p, "w", encoding="utf-8").write(s.replace(old, new, 1))
print("patched")
