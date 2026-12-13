#!/usr/bin/env bash
set -eu
D=/root/openwrt/package/kernel/rtl8192cd/src
python3 - <<'PY'
p = "/root/openwrt/package/kernel/rtl8192cd/src/net/ipx.h"
s = open(p).read()
# drop duplicate AppleTalk structs: mainline still ships linux/atalk.h
start = s.index("/* AppleTalk AARP */")
end = s.index("#endif /* _NET_IPX_H */")
s = s[:start] + "#include <linux/atalk.h>\n\n" + s[end:]
open(p, "w").write(s)
print("ipx.h now uses linux/atalk.h")

p2 = "/root/openwrt/package/kernel/rtl8192cd/src/8192cd_psk.c"
t = open(p2).read()
t = t.replace("static int MIN(unsigned char *ucStr1, unsigned char *ucStr2, unsigned int ulLen)",
              "static int rtk_min_cmp(unsigned char *ucStr1, unsigned char *ucStr2, unsigned int ulLen)")
t = t.replace("if (MIN(addr1, addr2, ETHER_ADDRLEN) <= 0)",
              "if (rtk_min_cmp(addr1, addr2, ETHER_ADDRLEN) <= 0)")
t = t.replace("if (MIN(nonce1, nonce2, KEY_NONCE_LEN) <= 0)",
              "if (rtk_min_cmp(nonce1, nonce2, KEY_NONCE_LEN) <= 0)")
open(p2, "w").write(t)
print("psk MIN renamed")
PY
tail -6 "$D/net/ipx.h"
grep -n 'rtk_min_cmp' "$D/8192cd_psk.c"
