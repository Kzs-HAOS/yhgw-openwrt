#!/usr/bin/env python3
"""Send SysRq-b over serial to reboot, then try to stop U-Boot autoboot."""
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

print("[sysrq] break + b")
p.send_break(duration=0.4)
time.sleep(0.3)
p.write(b"b")
p.flush()
time.sleep(2.0)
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
print("\n[TAIL]", buf[-200:])
