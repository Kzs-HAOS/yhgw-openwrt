#!/usr/bin/env python3
"""Capture multiple consecutive shell commands with generous read windows."""
import sys
import time

import serial

sys.stdout.reconfigure(encoding="utf-8", errors="replace")
port = sys.argv[1]
cmds = sys.argv[2:]
p = serial.Serial(port, 115200, timeout=0.2)
try:
    p.dtr = False
    p.rts = False
except Exception:
    pass
p.reset_input_buffer()
for cmd in cmds:
    print("\n===== $ %s =====" % cmd)
    p.write((cmd + "\r\n").encode())
    p.flush()
    buf = b""
    last = time.time()
    end = time.time() + 25
    while time.time() < end:
        d = p.read(4096)
        if d:
            buf += d
            last = time.time()
            sys.stdout.write(d.decode("utf-8", errors="replace"))
            sys.stdout.flush()
        elif time.time() - last > 3:
            break
p.close()
print("\n[CSEQDONE]")
