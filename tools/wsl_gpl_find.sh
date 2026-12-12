#!/usr/bin/env bash
cd ~/gpl3000 || exit 1
git ls-tree -r --name-only HEAD > /tmp/gpl_paths.txt
echo "total=$(wc -l < /tmp/gpl_paths.txt)"
grep -i 'rtl9607' /tmp/gpl_paths.txt | head -20
echo '== pcie driver files =='
grep -i -E 'pcie' /tmp/gpl_paths.txt | grep -i -E 'realtek|rtk|9607' | head -20
echo '== linux dirs =='
grep -E '^linux-5\.10\.x/drivers/pci/controller/' /tmp/gpl_paths.txt | head -20
