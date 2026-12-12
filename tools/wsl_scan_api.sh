#!/usr/bin/env bash
cd /root/openwrt/package/kernel/rtl8192cd/src || exit 1
for s in strlcpy class_create netif_napi_add setup_timer init_timer del_timer register_netdevice unregister_netdevice; do
  echo "== $s =="
  grep -rn "$s" --include='*.c' --include='*.h' . | head -4
done
