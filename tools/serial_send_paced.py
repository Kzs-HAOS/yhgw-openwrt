#!/usr/bin/env python3
"""Send a long command to U-Boot in small paced chunks (UART has no flow control)."""
import sys
import time

import serial

sys.stdout.reconfigure(encoding="utf-8", errors="replace")
port = sys.argv[1]
path = sys.argv[2]
delay = float(sys.argv[3]) if len(sys.argv) > 3 else 0.02

cmd = open(path, "r", encoding="utf-8").read().strip()
p = serial.Serial(port, 115200, timeout=0.2)
try:
    p.dtr = False
    p.rts = False
except Exception:
    pass
time.sleep(0.3)
p.reset_input_buffer()
# leave any quote-continuation state first
p.write(b"\x03")
p.flush()
time.sleep(0.5)
p.write(b"\r")
p.flush()
time.sleep(0.5)
p.reset_input_buffer()

for i in range(0, len(cmd), 12):
    p.write(cmd[i:i + 12].encode())
    p.flush()
    time.sleep(delay)
p.write(b"\r")
p.flush()
time.sleep(1.5)
buf = b""
end = time.time() + 3
while time.time() < end:
    d = p.read(4096)
    if d:
        buf += d
p.close()
print(buf.decode("utf-8", errors="replace"))
