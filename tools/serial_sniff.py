#!/usr/bin/env python3
"""被动抓取串口控制台输出（只读，不向设备发送任何字节）。
用法: python tools/serial_sniff.py --port COM6 --baud 115200 --seconds 25
"""
import argparse
import sys
import time

import serial

sys.stdout.reconfigure(encoding="utf-8", errors="replace")


def main() -> int:
    ap = argparse.ArgumentParser()
    ap.add_argument("--port", default="COM6")
    ap.add_argument("--baud", type=int, default=115200)
    ap.add_argument("--seconds", type=float, default=20.0)
    ap.add_argument("--out", default=None)
    args = ap.parse_args()

    out_path = args.out or time.strftime("logs/console_%Y%m%d_%H%M%S.log")
    port = serial.Serial()
    port.port = args.port
    port.baudrate = args.baud
    port.bytesize = serial.EIGHTBITS
    port.parity = serial.PARITY_NONE
    port.stopbits = serial.STOPBITS_ONE
    port.timeout = 0.2
    port.open()
    # 打开后立刻拉低 DTR/RTS（部分 CH340 会把 DTR 接到目标复位脚）
    try:
        port.dtr = False
        port.rts = False
    except Exception:
        pass
    port.reset_input_buffer()

    total = 0
    deadline = time.time() + args.seconds
    with open(out_path, "wb") as f:
        while time.time() < deadline:
            data = port.read(4096)
            if data:
                f.write(data)
                f.flush()
                total += len(data)
                sys.stdout.write(data.decode("utf-8", errors="replace"))
                sys.stdout.flush()
    port.close()
    print(f"\n\n[saved {total} bytes -> {out_path}]")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
