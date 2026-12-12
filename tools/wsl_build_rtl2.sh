#!/usr/bin/env bash
cd /root/openwrt || exit 1
export PATH=/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin
export FORCE_UNSAFE_CONFIGURE=1
make package/kernel/rtl8192cd/clean >/dev/null 2>&1
make package/kernel/rtl8192cd/compile V=s -j8 > /tmp/rtl_build2.log 2>&1
echo "RC=$?"
grep -m20 "error:" /tmp/rtl_build2.log
tail -8 /tmp/rtl_build2.log
