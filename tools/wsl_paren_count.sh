#!/usr/bin/env bash
P=/root/openwrt/package/kernel/rtl8192cd/src/8192cd_osdep.c
awk 'NR>=1736 && NR<=1774 {printf "%d:%s\n", NR, $0}' "$P"
echo "==== paren counts per line ===="
awk 'NR>=1736 && NR<=1774 {
  line=$0; o=gsub(/\(/,"(",line); c=gsub(/\)/,")",line);
  printf "%d: open=%d close=%d net=%d\n", NR, o, c, o-c
}' "$P"
