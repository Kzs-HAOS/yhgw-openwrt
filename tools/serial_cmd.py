#!/usr/bin/env python3
"""Run one shell command over serial and capture output for N seconds."""
import sys
import time

import serial

sys.stdout.reconfigure(encoding="utf-8", errors="replace")
port = sys.argv[1]
cmd = sys.argv[2]
seconds = float(sys.argv[3]) if len(sys.argv) > 3 else 20.0

p = serial.Serial(port, 115200, timeout=0.2)
try:
    p.dtr = False
    p.rts = False
except Exception:
    pass
p.reset_input_buffer()
p.write((cmd + "\r\n").encode())
p.flush()
buf = b""
end = time.time() + seconds
while time.time() < end:
    d = p.read(4096)
    if d:
        buf += d
        sys.stdout.write(d.decode("utf-8", errors="replace"))
        sys.stdout.flush()
p.close()
print("\n[CAPTURE_DONE %d bytes]" % len(buf))
