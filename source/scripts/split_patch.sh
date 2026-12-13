#!/usr/bin/env bash
set -e
cd /tmp
rm -f pr_part*.patch
awk '/^From [0-9a-f]{40} /{n++} {print > ("/tmp/pr_part" n ".patch")}' pr24554.patch
wc -l pr_part*.patch
