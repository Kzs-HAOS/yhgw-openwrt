#!/usr/bin/env bash
cd /tmp || exit 1
curl -s -m 25 'https://api.github.com/users/jameywine/repos?per_page=100' -o repos.json
echo "size=$(wc -c < repos.json)"
grep -o '"name": *"[^"]*"' repos.json | head -40
for r in GPL-for-GP3000 GPL-for-GP3000-1 rtl9607c-sdk tonly-gpl; do
  echo "--- $r"
  timeout 15 git ls-remote "https://github.com/jameywine/$r.git" HEAD 2>&1 | head -2
done
