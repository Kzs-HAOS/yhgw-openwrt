#!/bin/bash
set -e
export PATH=/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin
F=/root/openwrt/build_dir/target-mips_24kc_musl/fstools-2026.07.25~2aa16407/libfstools/mtd.c
python3 - "$F" <<'PYEOF'
import sys
p = sys.argv[1]
s = open(p).read()
if 'detect ext4/f2fs on mtd block devices' not in s:
    anchor = '\tif (v->type == UBIVOLUME && deadc0de == 0xffffffff) {'
    add = '''\t/* detect ext4/f2fs on mtd block devices */
\t{
\t\t__u32 magic;

\t\tif (pread(p->fd, &magic, sizeof(magic), 0x400) == sizeof(magic) &&
\t\t    magic == cpu_to_le32(0xF2F52010))
\t\t\treturn FS_F2FS;

\t\tif (pread(p->fd, &magic, sizeof(magic), 0x438) == sizeof(magic) &&
\t\t    (le32_to_cpu(magic) & 0xffff) == 0xef53)
\t\t\treturn FS_EXT4;
\t}

'''
    assert anchor in s, 'anchor not found'
    s = s.replace(anchor, add + anchor, 1)
    open(p, 'w').write(s)
    print('PATCHED')
else:
    print('ALREADY PATCHED')
PYEOF
rm -f /root/openwrt/build_dir/target-mips_24kc_musl/fstools-2026.07.25~2aa16407/.built
cd /root/openwrt
make -j8 > /tmp/build20.log 2>&1
echo BUILD_EXIT=$?
tail -n 5 /tmp/build20.log
cd /tmp
rm -rf yhgw_su7
mkdir yhgw_su7
cd yhgw_su7
tar xf /root/openwrt/bin/targets/realtek/rtl960x/openwrt-realtek-rtl960x-youhua_yhgw-squashfs-sysupgrade.bin
ls -l sysupgrade-youhua_yhgw/
cp -f sysupgrade-youhua_yhgw/kernel /mnt/c/Users/Km070/Documents/Trae-CN/temp_20261204_01/dumps/kernel-youhua.bin
cp -f sysupgrade-youhua_yhgw/root /mnt/c/Users/Km070/Documents/Trae-CN/temp_20261204_01/dumps/rootfs-youhua.bin
md5sum /mnt/c/Users/Km070/Documents/Trae-CN/temp_20261204_01/dumps/kernel-youhua.bin /mnt/c/Users/Km070/Documents/Trae-CN/temp_20261204_01/dumps/rootfs-youhua.bin
