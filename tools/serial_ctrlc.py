#!/usr/bin/env python3
"""Send raw control bytes and capture the response."""
import sys
import time

import serial

sys.stdout.reconfigure(encoding="utf-8", errors="replace")
port = sys.argv[1]
# sequence: CTRL-C, newline, help, newline
p = serial.Serial(port, 115200, timeout=0.2)
try:
    p.dtr = False
    p.rts = False
except Exception:
    pass
p.reset_input_buffer()
for payload in (b"\x03", b"\r\n", b"help\r\n", b"\r\n"):
    p.write(payload)
    p.flush()
    time.sleep(0.5)
    buf = b""
    end = time.time() + 6
    while time.time() < end:
        d = p.read(4096)
        if d:
            buf += d
            sys.stdout.write(d.decode("utf-8", errors="replace"))
            sys.stdout.flush()
        else:
            time.sleep(0.1)
p.close()
print("\n[DONE]")
