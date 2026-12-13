#!/usr/bin/env python3
"""处理各种控制台登录状态：Password: 挂起 / Login: 提示，直到拿到 # 提示符。"""
import sys
import time

import serial

sys.stdout.reconfigure(encoding="utf-8", errors="replace")

USER, PW = "admin", "1234"


def rd(p, sec):
    buf = b""
    end = time.time() + sec
    while time.time() < end:
        buf += p.read(4096)
    sys.stdout.write(buf.decode("utf-8", errors="replace"))
    sys.stdout.flush()
    return buf.decode("utf-8", errors="replace")


def main() -> int:
    p = serial.Serial(sys.argv[1] if len(sys.argv) > 1 else "COM6", 115200, timeout=0.2)
    try:
        p.dtr = False
        p.rts = False
    except Exception:
        pass
    p.reset_input_buffer()
    for _ in range(6):
        p.write(b"\r\n")
        p.flush()
        out = rd(p, 2.5)
        if "Password:" in out:
            p.write((PW + "\r").encode())
            p.flush()
            out = rd(p, 3)
            if "#" in out:
                print("\n[LOGGED_IN]")
                p.close()
                return 0
            continue
        if "Login:" in out:
            p.write((USER + "\r").encode())
            p.flush()
            out2 = rd(p, 2.5)
            if "Password:" in out2:
                p.write((PW + "\r").encode())
                p.flush()
                out3 = rd(p, 3)
                if "#" in out3:
                    print("\n[LOGGED_IN]")
                    p.close()
                    return 0
            continue
        if "#" in out:
            print("\n[ALREADY_SHELL]")
            p.close()
            return 0
    p.close()
    print("\n[FAILED]")
    return 1


if __name__ == "__main__":
    raise SystemExit(main())
