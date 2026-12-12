#!/usr/bin/env bash
grep -E '^linux-5\.10\.x/arch/mips/rtl9607c/' /tmp/gpl_paths.txt
echo '== pcie in drivers/pci =='
grep '/drivers/pci/' /tmp/gpl_paths.txt | grep -i -E 'rtl|otto|realtek' | head -20
