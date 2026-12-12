#!/usr/bin/env bash
set -eu
D=/root/openwrt/package/kernel/rtl8192cd/src
# disable wpa3 internal stack (its header is empty in the GPL tree)
sed -i 's/^CONFIG_RTL_WPA3_SUPPORT:=y/CONFIG_RTL_WPA3_SUPPORT:=n/' "$D/config.mk"
# timer API compat for Linux >= 6.15 (del_timer -> timer_delete etc.)
python3 - <<'PY'
p = "/root/openwrt/package/kernel/rtl8192cd/src/osdep_service.h"
s = open(p).read()
marker = "#include <linux/timer.h>\n"
compat = """#include <linux/timer.h>

/* Linux >= 6.15 renamed the legacy timer APIs */
#ifndef del_timer_sync
#define del_timer_sync timer_delete_sync
#endif
#ifndef del_timer
#define del_timer timer_delete
#endif
#ifndef from_timer
#define from_timer(var, callback_timer, timer_fieldname) \\
\ttimer_container_of(var, callback_timer, timer_fieldname)
#endif
"""
if "renamed the legacy timer APIs" not in s:
    s = s.replace(marker, compat, 1)
    open(p, "w").write(s)
print("patched")
PY
grep -n "renamed the legacy timer APIs" "$D/osdep_service.h"
grep -n 'CONFIG_RTL_WPA3_SUPPORT' "$D/config.mk"
