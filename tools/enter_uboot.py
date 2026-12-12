#!/usr/bin/env python3
"""重启设备并在 bootdelay 期间持续发送空格以进入 U-Boot 提示符。"""
import sys
import time

import serial

sys.stdout.reconfigure(encoding="utf-8", errors="replace")


def main() -> int:
    port = sys.argv[1] if len(sys.argv) > 1 else "COM6"
    p = serial.Serial(port, 115200, timeout=0.1)
    try:
        p.dtr = False
        p.rts = False
    except Exception:
        pass
    p.reset_input_buffer()
    p.write(b"reboot\r\n")
    p.flush()
    time.sleep(2.5)
    p.reset_input_buffer()

    buf = b""
    end = time.time() + 25
    last_key = 0.0
    while time.time() < end:
        if time.time() - last_key > 0.08:
            p.write(b" ")
            p.flush()
            last_key = time.time()
        d = p.read(4096)
        if d:
            buf += d
            sys.stdout.write(d.decode("utf-8", errors="replace"))
            sys.stdout.flush()
            if b"9607C/9603C#" in buf[-400:]:
                print("\n[UBOOT_READY]")
                p.close()
                return 0
    p.close()
    print("\n[NOT_READY]")
    return 1


if __name__ == "__main__":
    raise SystemExit(main())
