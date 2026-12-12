#!/usr/bin/env python3
"""Try to log in on the stock console and report the actual prompts/output."""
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


def send(text, wait=2.0):
    print(">>> %r" % text)
    p.write(text.encode() + b"\r\n")
    p.flush()
    end = time.time() + wait
    last = time.time()
    while time.time() < end:
        d = p.read(4096)
        if d:
            sys.stdout.write(d.decode("utf-8", errors="replace"))
            sys.stdout.flush()
            last = time.time()
        elif time.time() - last > 0.5 and time.time() > end - 0.3:
            break


send("", 3)
send("admin", 3)
send("1234", 3)
send("echo LOGIN_OK", 3)
p.close()
print("\n[DONE]")
