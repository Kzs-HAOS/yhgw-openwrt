#!/usr/bin/env bash
# Linux 6.18 no longer routes SIOCDEVPRIVATE through ndo_do_ioctl.
# Add an ndo_siocdevprivate shim so mibset's 0x89f1 reaches rtl8192cd_ioctl().
set -eu

F=/root/openwrt/package/kernel/rtl8192cd/src/8192cd_osdep.c
[ -f "$F" ] || { echo "NOT FOUND: $F" >&2; exit 1; }
cp -n "$F" "$F.bak.siocdevprivate"

python3 - "$F" <<'PYEOF'
import sys

p = sys.argv[1]
s = open(p, encoding="utf-8", errors="surrogateescape").read()

shim = '''#if LINUX_VERSION_CODE >= KERNEL_VERSION(5, 15, 0)
/*
 * Linux 5.15+ routes SIOCDEVPRIVATE..SIOCDEVPRIVATE+15 through
 * ndo_siocdevprivate instead of ndo_do_ioctl.  Without this shim the
 * vendor MIB ioctl (SIOCDEVPRIVATE + 1 = 0x89f1, used by mibset) never
 * reaches rtl8192cd_ioctl(), which is why set_mib fails with EPERM.
 */
static int rtl8192cd_siocdevprivate(struct net_device *dev, struct ifreq *ifr,
\t\t\t\t    void __user *data, u32 cmd)
{
\treturn rtl8192cd_ioctl(dev, ifr, cmd);
}
#endif

'''

if 'rtl8192cd_siocdevprivate' not in s:
    anchor = '#if defined(__LINUX_2_6__) && !defined(CONFIG_COMPAT_NET_DEV_OPS)\nstatic const struct net_device_ops rtl8192cd_netdev_ops = {'
    assert anchor in s, 'netdev_ops anchor not found'
    s = s.replace(anchor, shim + anchor, 1)
    print('SHIM_ADDED')
else:
    print('SHIM_ALREADY_PRESENT')

old = '        .ndo_do_ioctl           = rtl8192cd_ioctl,\n'
new = old + '''#if LINUX_VERSION_CODE >= KERNEL_VERSION(5, 15, 0)
        .ndo_siocdevprivate     = rtl8192cd_siocdevprivate,
#endif
'''
n = s.count(old)
assert n > 0, 'ndo_do_ioctl not found'
s = s.replace(old, new)
print('OPS_PATCHED=%d' % n)

open(p, 'w', encoding='utf-8', errors='surrogateescape').write(s)
PYEOF

grep -n 'ndo_siocdevprivate\|rtl8192cd_siocdevprivate' "$F" | head -20
echo "PATCH_DONE $F"
