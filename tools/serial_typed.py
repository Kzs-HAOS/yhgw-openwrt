#!/usr/bin/env python3
"""Send command-file lines char-by-char with small delays so U-Boot does not
drop bytes, then capture output. Usage: serial_typed.py COM6 file.txt [seconds]
"""
import sys
import time

import serial

sys.stdout.reconfigure(encoding="utf-8", errors="replace")
port = sys.argv[1]
path = sys.argv[2]
seconds = float(sys.argv[3]) if len(sys.argv) > 3 else 60.0
char_delay = float(sys.argv[4]) if len(sys.argv) > 4 else 0.006

with open(path, "r", encoding="utf-8") as f:
    lines = [ln.rstrip("\r\n") for ln in f if ln.strip()]

p = serial.Serial(port, 115200, timeout=0.2)
try:
    p.dtr = False
    p.rts = False
except Exception:
    pass
p.reset_input_buffer()


def drain():
    out = b""
    while True:
        d = p.read(4096)
        if not d:
            break
        out += d
    if out:
        sys.stdout.write(out.decode("utf-8", errors="replace"))
        sys.stdout.flush()
    return out


for line in lines:
    sys.stdout.write("\n>>> " + line + "\n")
    sys.stdout.flush()
    for ch in line:
        p.write(ch.encode("utf-8"))
        p.flush()
        time.sleep(char_delay)
    p.write(b"\r")
    p.flush()
    time.sleep(0.4)
    drain()

print("\n=== CAPTURE PHASE ===")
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
