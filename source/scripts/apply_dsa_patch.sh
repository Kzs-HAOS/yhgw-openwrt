#!/usr/bin/env bash
set -e
cd /root/openwrt
git apply --exclude='target/linux/realtek/rtl960x/config-6.18' /tmp/pr_part1.patch
echo APPLIED1
git apply --check /tmp/pr_part2.patch
echo CHECK2_OK
git apply /tmp/pr_part2.patch
echo APPLIED2
git apply --check /tmp/pr_part3.patch
echo CHECK3_OK
git apply /tmp/pr_part3.patch
echo APPLIED3
