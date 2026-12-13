#!/usr/bin/env python3
"""Login to stock firmware console (admin/1234), reboot, and catch U-Boot."""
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


def drain(seconds):
    buf = b""
    end = time.time() + seconds
    while time.time() < end:
        d = p.read(4096)
        if d:
            buf += d
            sys.stdout.write(d.decode("utf-8", errors="replace"))
            sys.stdout.flush()
    return buf


def wait_for(needle, timeout):
    buf = b""
    end = time.time() + timeout
    while time.time() < end:
        d = p.read(4096)
        if d:
            buf += d
            sys.stdout.write(d.decode("utf-8", errors="replace"))
            sys.stdout.flush()
            if needle in buf:
                return True
    return False


# Wake up console
p.write(b"\r\n")
p.flush()
drain(1.5)

# Login if needed
p.write(b"admin\r\n")
p.flush()
drain(0.8)
p.write(b"1234\r\n")
p.flush()
drain(1.5)

# Ensure shell prompt, then reboot
p.write(b"echo READY_SHELL\r\n")
p.flush()
drain(1.5)

p.write(b"reboot\r\n")
p.flush()
time.sleep(1.0)
p.reset_input_buffer()

# Spam spaces to interrupt autoboot
buf = b""
end = time.time() + 30
last = 0.0
while time.time() < end:
    if time.time() - last > 0.05:
        p.write(b" ")
        p.flush()
        last = time.time()
    d = p.read(4096)
    if d:
        buf += d
        sys.stdout.write(d.decode("utf-8", errors="replace"))
        sys.stdout.flush()
        if b"9607C/9603C#" in buf[-500:]:
            print("\n[UBOOT_READY]")
            p.close()
            raise SystemExit(0)

p.close()
print("\n[NOT_READY]")
raise SystemExit(1)
