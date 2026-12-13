#!/usr/bin/env python3
"""从设备 nc 监听端口拉取数据到本地文件（PC 作为 TCP 客户端）。
用法: python tools/nc_pull.py 10.0.0.29 5555 dumps/mtd11.bin
"""
import hashlib
import socket
import sys
import time

sys.stdout.reconfigure(encoding="utf-8", errors="replace")


def main() -> int:
    host, port, out = sys.argv[1], int(sys.argv[2]), sys.argv[3]
    s = socket.socket(socket.AF_INET, socket.SOCK_STREAM)
    s.settimeout(3.0)
    # 设备端 nc 监听可能刚启动，允许短暂重试
    for attempt in range(15):
        try:
            s.connect((host, port))
            break
        except OSError:
            if attempt == 14:
                print(f"CONNECT_FAIL {host}:{port}")
                return 1
            time.sleep(0.3)
    s.settimeout(10.0)
    h = hashlib.md5()
    total = 0
    last = time.time()
    with open(out, "wb") as f:
        while True:
            try:
                chunk = s.recv(65536)
            except socket.timeout:
                if time.time() - last > 15:
                    break
                continue
            if not chunk:
                break
            f.write(chunk)
            h.update(chunk)
            total += len(chunk)
            last = time.time()
    s.close()
    print(f"OK {out} size={total} md5={h.hexdigest()}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
