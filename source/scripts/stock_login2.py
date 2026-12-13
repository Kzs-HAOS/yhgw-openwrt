#!/usr/bin/env python3
"""Robust stock-console login with prompt synchronisation."""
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


def read_until(marker, timeout=15.0):
    buf = b""
    end = time.time() + timeout
    while time.time() < end:
        d = p.read(4096)
        if d:
            buf += d
            sys.stdout.write(d.decode("utf-8", errors="replace"))
            sys.stdout.flush()
            if marker.encode() in buf:
                return True
    return False


print("[sync]")
p.write(b"\r\n")
p.flush()
read_until("Login:", 10)

print("\n[send user]")
p.write(b"admin\r\n")
p.flush()
read_until("Password:", 6)

print("\n[send password]")
p.write(b"1234\r\n")
p.flush()
time.sleep(2.0)
d = p.read(8192)
sys.stdout.write(d.decode("utf-8", errors="replace"))
sys.stdout.flush()

print("\n[verify]")
p.write(b"echo LOGIN_OK\r\n")
p.flush()
time.sleep(2.0)
d = p.read(8192)
sys.stdout.write(d.decode("utf-8", errors="replace"))
sys.stdout.flush()
p.close()
print("\n[DONE]")
