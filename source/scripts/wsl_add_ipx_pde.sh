#!/usr/bin/env bash
set -eu
W=/mnt/c/Users/Km070/Documents/Trae-CN/temp_20261204_01/tools
D=/root/openwrt/package/kernel/rtl8192cd/src
mkdir -p "$D/net"
cp "$W/ipx.h" "$D/net/ipx.h"
# add PDE_DATA compat to compat header
python3 - <<'PY'
p = "/root/openwrt/package/kernel/rtl8192cd/src/compat_618.h"
s = open(p).read()
add = """
#include <linux/proc_fs.h>

/* procfs private-data helper was renamed in 6.8 */
#ifndef PDE_DATA
static inline void *PDE_DATA(const struct inode *inode)
{
	return pde_data(inode);
}
#endif
"""
if "PDE_DATA" not in s:
    s = s.replace("#include <asm/addrspace.h>\n", "#include <asm/addrspace.h>\n" + add, 1)
    open(p, "w").write(s)
print("compat updated")
PY
grep -n 'PDE_DATA\|proc_fs' "$D/compat_618.h"
ls -l "$D/net/ipx.h"
