#!/bin/bash
for u in \
  "https://ghproxy.net/https://github.com/openwrt/luci.git" \
  "https://gh-proxy.com/https://github.com/openwrt/luci.git" \
  "https://hub.fastgit.xyz/openwrt/luci.git" \
  "https://gitee.com/mirrors/luci.git" ; do
  echo "== $u"
  timeout 15 git ls-remote "$u" HEAD 2>&1 | head -2
done
