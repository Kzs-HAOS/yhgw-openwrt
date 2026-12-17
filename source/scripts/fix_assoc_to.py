#!/usr/bin/env python3
# Fix RTL8192CD assoc timeout: ASSOC_TO 5s -> 300s.
# Root cause: station expire_to initialized to assoc_to=5s at association;
# if no rx data within 5s after WPA handshake (phone sleeps), station is
# expired and DEL_STA'd -> "connects then drops / cannot connect".
import os

OLD = "#define ASSOC_TO\t\tRTL_SECONDS_TO_JIFFIES(5)"
NEW = "#define ASSOC_TO\t\tRTL_SECONDS_TO_JIFFIES(300)"

paths = [
    "/root/openwrt/package/kernel/rtl8192cd/src/8192cd_cfg.h",
    "/root/openwrt/build_dir/target-mips_24kc_musl/linux-realtek_rtl960x/rtl8192cd/8192cd_cfg.h",
]

for p in paths:
    if not os.path.exists(p):
        print("SKIP (missing):", p)
        continue
    with open(p, "r", encoding="utf-8", errors="surrogateescape") as f:
        data = f.read()
    n = data.count(OLD)
    if n != 1:
        print("WARN count=%d in %s -> skip" % (n, p))
        continue
    data = data.replace(OLD, NEW, 1)
    with open(p, "w", encoding="utf-8", errors="surrogateescape") as f:
        f.write(data)
    print("PATCHED:", p)
