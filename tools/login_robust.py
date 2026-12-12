#!/usr/bin/env python3
"""针对该光猫登录提示反复重生的状态机：看到 Login: 立刻发用户名，看到 Password: 发密码。"""
import sys
import time

import serial

sys.stdout.reconfigure(encoding="utf-8", errors="replace")

USER, PW = "admin", "1234"


def main() -> int:
    p = serial.Serial(sys.argv[1] if len(sys.argv) > 1 else "COM6", 115200, timeout=0.1)
    try:
        p.dtr = False
        p.rts = False
    except Exception:
        pass
    p.reset_input_buffer()
    state = "idle"
    buf = ""
    end = time.time() + 45
    while time.time() < end:
        chunk = p.read(4096).decode("utf-8", errors="replace")
        if chunk:
            buf += chunk
            sys.stdout.write(chunk)
            sys.stdout.flush()
        if "#" in buf[-200:]:
            print("\n[LOGGED_IN]")
            p.close()
            return 0
        if "Password:" in buf[-200:]:
            if state != "pw":
                p.write((PW + "\r").encode())
                p.flush()
                state = "pw"
                buf = ""
            continue
        if "Login:" in buf[-200:]:
            if state != "user":
                p.write((USER + "\r").encode())
                p.flush()
                state = "user"
                buf = ""
            continue
        if "Login incorrect" in chunk or "incorrect" in chunk:
            state = "idle"
    p.close()
    print("\n[FAILED]")
    return 1


if __name__ == "__main__":
    raise SystemExit(main())
