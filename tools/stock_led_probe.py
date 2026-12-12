#!/usr/bin/env python3
"""Log in to the stock firmware console and dump LED/GPIO related info."""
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


def send(text, wait=3.0):
    print("\n>>> %s" % text)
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
        elif time.time() - last > 0.6:
            break


send("", 2)
send("admin", 2)
send("1234", 3)
send("echo LOGIN_OK", 2)
send("ls /proc | grep -i led", 3)
send("cat /proc/led_profile", 3)
send("cat /proc/led_test", 4)
send("cat /proc/gpio", 5)
send("cat /proc/led_power", 3)
send("cat /proc/led_wifi", 3)
send("cat /proc/led_usb", 3)
send("dmesg | grep -i led", 4)
send("iwpriv wlan0 get_mib led_type", 3)
p.close()
print("\n[DONE]")
