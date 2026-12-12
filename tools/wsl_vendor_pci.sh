#!/usr/bin/env bash
F=/root/rtl9607c_pci.c
grep -n '^static\|^int\|^void\|IC-B\|IC-A\|2\.5G\|Link@\|reset try\|phy_ver\|REVC\|revc\|ltssm\|0x728\|0x80c\|GEN2\|gen2' "$F" | head -60
