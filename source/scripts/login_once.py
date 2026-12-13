#!/usr/bin/env python3
"""单次对齐登录：等待 Login: -> 发送用户名 -> 等待 Password: -> 发送密码 -> 看结果。
用法: python tools/login_once.py COM6 admin 1234
"""
import sys
import time

import serial

sys.stdout.reconfigure(encoding="utf-8", errors="replace")


def stream(p: serial.Serial, seconds: float) -> str:
    buf = b""
    end = time.time() + seconds
    while time.time() < end:
        buf += p.read(4096)
    text = buf.decode("utf-8", errors="replace")
    sys.stdout.write(text)
    sys.stdout.flush()
    return text


def wait_token(p: serial.Serial, token: str, timeout: float) -> str:
    buf = b""
    end = time.time() + timeout
    while time.time() < end:
        chunk = p.read(4096)
        if chunk:
            buf += chunk
            sys.stdout.write(chunk.decode("utf-8", errors="replace"))
            sys.stdout.flush()
            if token.encode() in buf:
                break
    return buf.decode("utf-8", errors="replace")


def main() -> int:
    port, user, pw = sys.argv[1], sys.argv[2], sys.argv[3]
    p = serial.Serial(port, 115200, timeout=0.2)
    try:
        p.dtr = False
        p.rts = False
    except Exception:
        pass
    p.reset_input_buffer()
    p.write(b"\r\n")
    p.flush()
    seen = wait_token(p, "Login:", 10)
    if "Login:" not in seen:
        print("\n[NO_LOGIN_PROMPT]")
        p.close()
        return 2
    p.write((user + "\r").encode())
    p.flush()
    seen = wait_token(p, "Password:", 10)
    if "Password:" not in seen:
        print("\n[NO_PASSWORD_PROMPT]")
        p.close()
        return 3
    p.write((pw + "\r").encode())
    p.flush()
    out = stream(p, 4)
    ok = ("#" in out) or ("$" in out)
    print(f"\n[LOGIN_{'OK' if ok else 'FAIL'}]")
    p.close()
    return 0 if ok else 1


if __name__ == "__main__":
    raise SystemExit(main())
