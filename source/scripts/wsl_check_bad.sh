#!/usr/bin/env bash
D=/root/gpl_src/rtl8192cd
echo "files: $(find $D -type f | wc -l)"
bad=$(grep -rl 'Package size exceeded' "$D" 2>/dev/null | wc -l)
echo "bad(jsdelivr error pages): $bad"
grep -rl 'Package size exceeded' "$D" 2>/dev/null | head -5
# remove bad ones so they can be re-downloaded
grep -rl 'Package size exceeded' "$D" 2>/dev/null | while read -r f; do rm -f "$f"; done
echo "after cleanup: $(find $D -type f | wc -l)"
