#!/usr/bin/env python3
"""Cancel any pending shell line and verify the shell executes commands."""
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

steps = [b"\x03", b"\r\n", b"echo HELLO123\r\n", b"\r\n", b"echo HELLO456\r\n"]
end_all = time.time() + 20
for payload in steps:
    p.write(payload)
    p.flush()
    t_end = time.time() + 2.5
    while time.time() < t_end:
        d = p.read(4096)
        if d:
            sys.stdout.write(d.decode("utf-8", errors="replace"))
            sys.stdout.flush()
p.close()
print("\n[DONE]")
