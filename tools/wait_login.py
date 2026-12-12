#!/usr/bin/env python3
"""等待设备串口出现登录提示或 shell 提示符（周期性发送回车）。
用法: python tools/wait_login.py COM6 300
"""
import sys
import time

import serial

sys.stdout.reconfigure(encoding="utf-8", errors="replace")


def main() -> int:
    port = sys.argv[1] if len(sys.argv) > 1 else "COM6"
    deadline = time.time() + (float(sys.argv[2]) if len(sys.argv) > 2 else 300.0)
    p = serial.Serial(port, 115200, timeout=0.2)
    try:
        p.dtr = False
        p.rts = False
    except Exception:
        pass
    p.reset_input_buffer()
    last_tx = 0.0
    buf = b""
    while time.time() < deadline:
        chunk = p.read(4096)
        if chunk:
            buf += chunk
            sys.stdout.write(chunk.decode("utf-8", errors="replace"))
            sys.stdout.flush()
        now = time.time()
        if now - last_tx > 4.0:
            p.write(b"\r\n")
            p.flush()
            last_tx = now
        if b"Login:" in buf or b"login:" in buf or b"\n# " in buf or b"#\r" in buf:
            print("\n[READY]")
            p.close()
            return 0
    p.close()
    print("\n[TIMEOUT]")
    return 1


if __name__ == "__main__":
    raise SystemExit(main())
