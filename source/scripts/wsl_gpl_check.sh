#!/bin/bash
cd /root/gpl3000 || exit 1
echo "--- files count:"
git ls-tree -r HEAD --name-only | wc -l
echo "--- sample:"
git ls-tree -r HEAD --name-only | sed -n '1,20p'
echo "--- pci related:"
git ls-tree -r HEAD --name-only | grep -i pci | sed -n '1,20p'
echo "--- phy related:"
git ls-tree -r HEAD --name-only | grep -i phy | sed -n '1,20p'
