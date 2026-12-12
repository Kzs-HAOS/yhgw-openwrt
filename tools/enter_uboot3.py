#!/usr/bin/env python3
"""Login to stock firmware (admin/1234), reboot, and catch U-Boot."""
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


def read_window(seconds):
    buf = b""
    end = time.time() + seconds
    while time.time() < end:
        d = p.read(4096)
        if d:
            buf += d
            sys.stdout.write(d.decode("utf-8", errors="replace"))
            sys.stdout.flush()
    return buf


def wait_any(needles, timeout):
    buf = b""
    end = time.time() + timeout
    while time.time() < end:
        d = p.read(4096)
        if d:
            buf += d
            sys.stdout.write(d.decode("utf-8", errors="replace"))
            sys.stdout.flush()
            for n in needles:
                if n in buf[-400:]:
                    return n
    return None


def send(s):
    p.write(s)
    p.flush()


# login sequence
send(b"\r\n")
read_window(1.0)
send(b"admin\r\n")
read_window(1.5)
send(b"1234\r\n")
read_window(2.0)
send(b"echo READY_SHELL\r\n")
read_window(1.5)
send(b"reboot\r\n")
p.flush()
time.sleep(1.0)
p.reset_input_buffer()

# interrupt autoboot
buf = b""
end = time.time() + 40
last = 0.0
while time.time() < end:
    if time.time() - last > 0.05:
        send(b" ")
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
