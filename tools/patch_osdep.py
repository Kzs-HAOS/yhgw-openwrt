#!/usr/bin/env python3
import re

P = "/root/openwrt/package/kernel/rtl8192cd/src/8192cd_osdep.c"
s = open(P, encoding="utf-8", errors="surrogateescape").read()

# 1) fix unbalanced parenthesis in the non-MBSSID beacon error branch
needle = "\t\t\t\t\t\t!(RTL_R8(TXPAUSE) & TXPAUSE_CHECK_FLAG)))){\n"
repl = "\t\t\t\t\t\t!(RTL_R8(TXPAUSE) & TXPAUSE_CHECK_FLAG))){\n"
if needle in s:
    s = s.replace(needle, repl, 1)
    print("paren fixed")
else:
    # try generic: locate the line at 1770
    lines = s.split("\n")
    idx = 1769
    print("line1770:", repr(lines[idx]))
    lines[idx] = lines[idx].replace("))){", ")){", 1)
    s = "\n".join(lines)
    print("paren fixed(line)", repr(lines[idx]))

# 2) min_free_kbytes no longer exists in 6.18; use a sane constant
s = s.replace("unsigned int mcst_min_mem = ((unsigned int)min_free_kbytes) * 7 / 6;",
              "unsigned int mcst_min_mem = ((unsigned int)4096) * 7 / 6;")
print("min_free_kbytes refs left:", s.count("min_free_kbytes"))

# 3) ensure the 8822B HAL cfg header is visible (it defines desc DMA sizes)
if "Hal8822BCfg.h" not in s:
    inc = '#include "WlanHAL/HalPrecomp.h"\n'
    add = inc + '\n#if defined(CONFIG_WLAN_HAL_8822BE)\n#include "WlanHAL/RTL88XX/RTL8822B/Hal8822BCfg.h"\n#endif\n'
    s = s.replace(inc, add, 1)
    print("8822B cfg include added")

open(P, "w", encoding="utf-8", errors="surrogateescape").write(s)
print("done")
