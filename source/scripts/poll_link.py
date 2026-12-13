#!/usr/bin/env python3
"""轮询设备 eth0 收包数 / 链路状态 / br0 地址，观察网线是否接通。
用法: python tools/poll_link.py COM6 30
"""
import re
import sys
import time

import serial

sys.stdout.reconfigure(encoding="utf-8", errors="replace")

CMD = "echo RXT=$(cat /sys/class/net/eth0/statistics/rx_packets) TXT=$(cat /sys/class/net/eth0/statistics/tx_packets) CAR=$(cat /sys/class/net/eth0/carrier); ip -4 addr show br0 | grep inet"


def main() -> int:
    port = sys.argv[1] if len(sys.argv) > 1 else "COM6"
    rounds = int(sys.argv[2]) if len(sys.argv) > 2 else 20
    p = serial.Serial(port, 115200, timeout=0.2)
    try:
        p.dtr = False
        p.rts = False
    except Exception:
        pass
    p.reset_input_buffer()
    for i in range(rounds):
        p.write((CMD + "\r\n").encode())
        p.flush()
        buf = b""
        end = time.time() + 1.5
        while time.time() < end:
            buf += p.read(4096)
        text = buf.decode("utf-8", errors="replace")
        rxt = re.search(r"RXT=(\d+)", text)
        txt = re.search(r"TXT=(\d+)", text)
        car = re.search(r"CAR=(\d+)", text)
        inet = re.search(r"inet ([0-9.]+/\d+)", text)
        print(
            f"[{i:02d}] rx={rxt.group(1) if rxt else '?'} tx={txt.group(1) if txt else '?'} "
            f"carrier={car.group(1) if car else '?'} br0={inet.group(1) if inet else '-'}",
            flush=True,
        )
        time.sleep(2.5)
    p.close()
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
