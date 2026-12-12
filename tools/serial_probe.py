#!/usr/bin/env python3
"""Probe current serial console state without changing anything."""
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
p.write(b"\r\n")
p.flush()
buf = b""
end = time.time() + 4
while time.time() < end:
    d = p.read(4096)
    if d:
        buf += d
        sys.stdout.write(d.decode("utf-8", errors="replace"))
        sys.stdout.flush()
p.close()
print("\n[PROBE_DONE len=%d]" % len(buf))
