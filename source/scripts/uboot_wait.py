#!/usr/bin/env python3
"""Wait for the device to power on, spam spaces to stop U-Boot autoboot,
and report when the U-Boot prompt shows up."""
import sys
import time

import serial

sys.stdout.reconfigure(encoding="utf-8", errors="replace")
port = sys.argv[1] if len(sys.argv) > 1 else "COM6"
max_secs = float(sys.argv[2]) if len(sys.argv) > 2 else 600
p = serial.Serial(port, 115200, timeout=0.2)
try:
    p.dtr = False
    p.rts = False
except Exception:
    pass
p.reset_input_buffer()

buf = b""
end = time.time() + max_secs
last_space = 0.0
while time.time() < end:
    if b"9607C/9603C#" not in buf[-4096:]:
        if time.time() - last_space > 0.05:
            p.write(b" ")
            p.flush()
            last_space = time.time()
    d = p.read(4096)
    if d:
        buf += d
        sys.stdout.write(d.decode("utf-8", errors="replace"))
        sys.stdout.flush()
        if b"9607C/9603C#" in buf[-4096:]:
            print("\n[UBOOT_READY]")
            p.close()
            raise SystemExit(0)
p.close()
print("\n[UBOOT_TIMEOUT]")
raise SystemExit(1)
