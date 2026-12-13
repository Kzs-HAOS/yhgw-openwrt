#!/usr/bin/env python3
"""向串口发送原始字节并捕获回应（用于发送 Ctrl-C 等）。
用法: python tools/serial_send.py COM6 --hex 03 --seconds 3
"""
import argparse
import sys
import time

import serial

sys.stdout.reconfigure(encoding="utf-8", errors="replace")


def main() -> int:
    ap = argparse.ArgumentParser()
    ap.add_argument("port")
    ap.add_argument("--hex", required=True, help="要发送的十六进制字节，如 03 表示 Ctrl-C")
    ap.add_argument("--seconds", type=float, default=5.0)
    ap.add_argument("--baud", type=int, default=115200)
    args = ap.parse_args()

    payload = bytes.fromhex(args.hex.replace(" ", ""))
    p = serial.Serial()
    p.port = args.port
    p.baudrate = args.baud
    p.timeout = 0.2
    p.open()
    try:
        p.dtr = False
        p.rts = False
    except Exception:
        pass
    p.reset_input_buffer()
    p.write(payload)
    p.flush()
    end = time.time() + args.seconds
    while time.time() < end:
        data = p.read(4096)
        if data:
            sys.stdout.write(data.decode("utf-8", errors="replace"))
            sys.stdout.flush()
    p.close()
    print()
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
