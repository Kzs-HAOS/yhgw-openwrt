#!/usr/bin/env python3
"""在 U-Boot 下执行 md.b 并把十六进制输出解析成二进制文件。
用法: python tools/uboot_md_dump.py COM6 0x83000000 0xC0000 dumps/mtd/mtd0_boot.bin
"""
import re
import sys
import time

import serial

sys.stdout.reconfigure(encoding="utf-8", errors="replace")

LINE_RE = re.compile(rb"^([0-9a-fA-F]{8}):((?: [0-9a-fA-F]{2}){1,16})")


def main() -> int:
    port, addr_s, size_s, out = sys.argv[1], sys.argv[2], sys.argv[3], sys.argv[4]
    addr = int(addr_s, 16)
    size = int(size_s, 16)
    p = serial.Serial(port, 115200, timeout=0.2)
    try:
        p.dtr = False
        p.rts = False
    except Exception:
        pass
    p.reset_input_buffer()

    cmd = f"md.b {addr_s} {size_s}\r\n"
    p.write(cmd.encode())
    p.flush()

    data = bytearray()
    expected_end = addr + size
    buf = b""
    deadline = time.time() + 900
    idle = time.time()
    while time.time() < deadline:
        chunk = p.read(4096)
        if not chunk:
            if time.time() - idle > 6:
                break
            continue
        idle = time.time()
        buf += chunk
        while b"\n" in buf:
            line, buf = buf.split(b"\n", 1)
            m = LINE_RE.match(line.strip())
            if m:
                data.extend(bytes.fromhex(m.group(2).decode()))
        if b"9607C/9603C#" in buf and len(data) >= size:
            break
    p.close()

    with open(out, "wb") as f:
        f.write(data)
    print(f"parsed={len(data)} expected={size} -> {out}")
    return 0 if len(data) == size else 1


if __name__ == "__main__":
    raise SystemExit(main())
