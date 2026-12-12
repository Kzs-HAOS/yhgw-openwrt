#!/usr/bin/env python3
"""Reboot the stock firmware and try to stop U-Boot autoboot, printing everything."""
import sys
import time

import serial

sys.stdout.reconfigure(encoding="utf-8", errors="replace")
port = sys.argv[1] if len(sys.argv) > 1 else "COM6"
p = serial.Serial(port, 115200, timeout=0.2)
try:
    p.dtr = False
    p.rts = False
except Exception:
    pass
p.reset_input_buffer()

p.write(b"\r\nreboot\r\n")
p.flush()
time.sleep(1.5)
p.reset_input_buffer()

buf = b""
end = time.time() + 35
last_space = 0.0
while time.time() < end:
    if time.time() - last_space > 0.03:
        p.write(b" ")
        p.flush()
        last_space = time.time()
    d = p.read(4096)
    if d:
        buf += d
        sys.stdout.write(d.decode("utf-8", errors="replace"))
        sys.stdout.flush()
p.close()
print("\n[TAIL]", buf[-160:])
