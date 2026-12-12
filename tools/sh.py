#!/usr/bin/env python3
"""在已登录的设备 Linux 串口 shell 中执行命令（带危险命令拦截）。
用法: python tools/sh.py COM6 "id" "uname -a"
"""
import re
import sys
import time

import serial

sys.stdout.reconfigure(encoding="utf-8", errors="replace")

FORBIDDEN = (
    "flash_erase", "nandwrite", "nanddump -o", "ubiformat", "mtd write", "mtd erase",
    "dd if=/dev/zero of=/dev/mtd", "of=/dev/mtd", "of=/dev/mtdblock", "rm -rf /",
    "mkfs", "ubiattach", "ubidetach", "fw_setenv", "saveenv", "mtd_debug write",
)

PROMPT = re.compile(rb"(\S+)?[#$] $")


def read_until_prompt(p: serial.Serial, idle: float = 1.0, hard: float = 60.0) -> bytes:
    buf = b""
    last = time.time()
    deadline = time.time() + hard
    while time.time() < deadline:
        chunk = p.read(4096)
        if chunk:
            buf += chunk
            last = time.time()
            sys.stdout.write(chunk.decode("utf-8", errors="replace"))
            sys.stdout.flush()
            if PROMPT.search(buf[-120:]):
                break
        elif time.time() - last > idle:
            break
    return buf


def main() -> int:
    if len(sys.argv) < 3:
        print(__doc__)
        return 2
    port, cmds = sys.argv[1], sys.argv[2:]
    p = serial.Serial(port, 115200, timeout=0.2)
    try:
        p.dtr = False
        p.rts = False
    except Exception:
        pass
    p.reset_input_buffer()

    for cmd in cmds:
        low = cmd.lower()
        if any(k in low for k in FORBIDDEN):
            print(f"\n[REFUSED] 危险命令未发送: {cmd}")
            continue
        print(f"\n===== $ {cmd} =====")
        p.write((cmd + "\r\n").encode())
        p.flush()
        read_until_prompt(p)
    p.close()
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
