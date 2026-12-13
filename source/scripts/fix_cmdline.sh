#!/bin/bash
set -e
export PATH=/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin
f=/root/openwrt/target/linux/realtek/rtl960x/config-6.18
sed -i 's|^# CONFIG_MIPS_CMDLINE_FROM_BOOTLOADER is not set|CONFIG_MIPS_CMDLINE_FROM_BOOTLOADER=y|' "$f"
sed -i 's|^CONFIG_MIPS_CMDLINE_FROM_DTB=y|# CONFIG_MIPS_CMDLINE_FROM_DTB is not set|' "$f"
sed -n '145,146p' "$f"
cd /root/openwrt
make -j8 > /tmp/build15.log 2>&1
echo BUILD_EXIT=$?
tail -n 3 /tmp/build15.log
ls -l bin/targets/realtek/rtl960x/*youhua_yhgw*
