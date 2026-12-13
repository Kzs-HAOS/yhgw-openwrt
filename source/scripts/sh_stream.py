#!/usr/bin/env python3
"""在设备 shell 中执行一条长命令并实时流式输出，直到看到结束标记或超时。
用法: python tools/sh_stream.py COM6 "命令" --timeout 120 --until POLL_DONE
"""
import argparse
import sys
import time

import serial

sys.stdout.reconfigure(encoding="utf-8", errors="replace")


def main() -> int:
    ap = argparse.ArgumentParser()
    ap.add_argument("port")
    ap.add_argument("cmd")
    ap.add_argument("--timeout", type=float, default=120.0)
    ap.add_argument("--until", default="__DONE__")
    args = ap.parse_args()

    p = serial.Serial(args.port, 115200, timeout=0.2)
    try:
        p.dtr = False
        p.rts = False
    except Exception:
        pass
    p.reset_input_buffer()
    p.write((args.cmd + "\r\n").encode())
    p.flush()

    buf = b""
    end = time.time() + args.timeout
    while time.time() < end:
        chunk = p.read(4096)
        if chunk:
            buf += chunk
            sys.stdout.write(chunk.decode("utf-8", errors="replace"))
            sys.stdout.flush()
            if args.until.encode() in buf:
                break
    p.close()
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
