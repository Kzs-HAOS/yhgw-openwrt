#!/bin/bash
I="/mnt/c/Users/Km070/WorkBuddy/temp_20261204_01/dumps/backup_20261209/mtd8_fixed_ftfix.img"
echo "=== upper/etc 顶层 ==="
debugfs -R "ls -l /upper/etc" "$I" 2>&1 | tail -60
echo "=== shadow ==="
debugfs -R "cat /upper/etc/shadow" "$I" 2>&1 | tail -20
echo "=== wireless ==="
debugfs -R "cat /upper/etc/config/wireless" "$I" 2>&1 | tail -50
echo "=== dropbear dir ==="
debugfs -R "ls -l /upper/etc/dropbear" "$I" 2>&1 | tail -30
