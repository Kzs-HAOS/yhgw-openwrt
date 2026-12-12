#!/usr/bin/env bash
cd /root/openwrt || exit 1
export PATH=/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin
export FORCE_UNSAFE_CONFIGURE=1
make -j8 > /tmp/image_build.log 2>&1
echo "RC=$?"
tail -5 /tmp/image_build.log
ls -l bin/targets/realtek/rtl960x/*youhua*initramfs-kernel.bin 2>/dev/null
