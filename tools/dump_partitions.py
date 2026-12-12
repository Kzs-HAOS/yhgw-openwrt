#!/usr/bin/env python3
"""通过串口下发监听命令 + PC 端 TCP 拉取，逐分区导出原厂固件。
仅读取 /dev/mtdX，不写 Flash。
用法: python tools/dump_partitions.py COM6 10.0.0.29
"""
import hashlib
import os
import socket
import sys
import time

import serial

sys.stdout.reconfigure(encoding="utf-8", errors="replace")

PARTITIONS = [
    (0, "boot", 0xC0000, 6000),
    (1, "env", 0x20000, 6001),
    (2, "env2", 0x20000, 6002),
    (3, "config", 0x300000, 6003),
    (4, "k0", 0x400000, 6004),
    (5, "r0", 0xF00000, 6005),
    (6, "k1", 0x400000, 6006),
    (7, "r1", 0xF00000, 6007),
    (8, "framework1", 0x800000, 6008),
    (9, "framework2", 0x800000, 6009),
    (10, "apps", 0x4100000, 6010),
    (11, "part011", 0x1000, 6011),
]


def pull(host: str, port: int, out_path: str, expect: int) -> tuple[int, str]:
    s = socket.socket(socket.AF_INET, socket.SOCK_STREAM)
    s.settimeout(4.0)
    for _ in range(20):
        try:
            s.connect((host, port))
            break
        except OSError:
            time.sleep(0.4)
    else:
        print(f"  CONNECT_FAIL {host}:{port}")
        return 0, ""
    s.settimeout(15.0)
    h = hashlib.md5()
    total = 0
    last = time.time()
    with open(out_path, "wb") as f:
        while True:
            try:
                chunk = s.recv(262144)
            except socket.timeout:
                if time.time() - last > 20:
                    break
                continue
            if not chunk:
                break
            f.write(chunk)
            h.update(chunk)
            total += len(chunk)
            last = time.time()
    s.close()
    flag = "OK" if total == expect else f"SIZE_MISMATCH(expect {expect})"
    print(f"  {flag} {out_path} size={total} md5={h.hexdigest()}")
    return total, h.hexdigest()


def main() -> int:
    port = sys.argv[1] if len(sys.argv) > 1 else "COM6"
    host = sys.argv[2] if len(sys.argv) > 2 else "10.0.0.29"
    os.makedirs("dumps/mtd", exist_ok=True)

    p = serial.Serial(port, 115200, timeout=0.2)
    try:
        p.dtr = False
        p.rts = False
    except Exception:
        pass
    p.reset_input_buffer()

    results = {}
    for idx, name, size, tport in PARTITIONS:
        out = f"dumps/mtd/mtd{idx}_{name}.bin"
        cmd = f"cat /dev/mtd{idx} | nc -l -p {tport} &"
        print(f"[{idx}] {name} cmd: {cmd}")
        p.write((cmd + "\r\n").encode())
        p.flush()
        time.sleep(0.7)
        total, md5 = pull(host, tport, out, size)
        results[idx] = (name, size, total, md5)
        # 读掉提示符
        p.read(4096)

    print("\n===== SUMMARY =====")
    ok = True
    for idx, name, size, tport in PARTITIONS:
        _, _, total, _ = results[idx]
        if total != size:
            ok = False
            print(f"!! mtd{idx} {name}: {total}/{size}")
    print("ALL_OK" if ok else "HAS_FAILURE")
    p.close()
    return 0 if ok else 1


if __name__ == "__main__":
    raise SystemExit(main())
