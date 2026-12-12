#!/bin/bash
S=/root/openwrt/package/kernel/rtl8192cd/src
grep -rn "request_firmware\|_fw.bin\|fw.bin\|load_fw\|LOAD_FW" "$S"/*.c "$S"/*.h "$S"/config.mk | head -n 30
echo ==== image files
grep -rn "8822Bfw" "$S"/data_rtl8822Bfw.c | head -n 3
echo ==== Makefile fw
grep -rn "fw" /root/openwrt/package/kernel/rtl8192cd/Makefile | head
echo ==== config fw
grep -rn "FW" "$S"/config.mk | head -n 20
