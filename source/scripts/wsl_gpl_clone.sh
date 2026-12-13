#!/usr/bin/env bash
cd ~ || exit 1
rm -rf gpl3000
timeout 480 git clone --depth 1 --filter=blob:none --no-checkout https://github.com/jameywine/GPL-for-GP3000.git gpl3000 2>&1 | tail -3
cd gpl3000 || exit 1
echo '== pcie related paths =='
git ls-tree -r --name-only HEAD | grep -i -E 'pcie|pci-' | head -40
echo '== top level =='
git ls-tree --name-only HEAD | head -30
