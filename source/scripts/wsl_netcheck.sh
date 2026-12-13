#!/usr/bin/env bash
set -u
echo "== resolv.conf =="
grep nameserver /etc/resolv.conf || true
echo "== ip route =="
ip route | head -5
for u in https://github.com https://codeload.github.com https://raw.githubusercontent.com https://gitee.com https://mirrors.tuna.tsinghua.edu.cn; do
  code=$(curl -s -o /dev/null -m 12 -w '%{http_code}' "$u" || echo FAIL)
  echo "$u -> $code"
done
