#!/usr/bin/env python3
"""TCP receiver for streaming MTD dumps from the router.

Wire format per connection: one header line "<name> <size>\\n" followed by
exactly <size> raw bytes. Files are written under dumps/flash_backup/.
"""
import hashlib
import os
import socket
import sys
import time

OUT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", "dumps", "flash_backup"))
os.makedirs(OUT, exist_ok=True)
HOST = "0.0.0.0"
PORT = int(sys.argv[1]) if len(sys.argv) > 1 else 9100
DEADLINE = float(sys.argv[2]) if len(sys.argv) > 2 else 1800.0

srv = socket.socket(socket.AF_INET, socket.SOCK_STREAM)
srv.setsockopt(socket.SOL_SOCKET, socket.SO_REUSEADDR, 1)
srv.bind((HOST, PORT))
srv.listen(8)
srv.settimeout(2.0)
print(f"[recv] listening on {HOST}:{PORT} -> {OUT}", flush=True)

end = time.time() + DEADLINE
while time.time() < end:
    try:
        conn, addr = srv.accept()
    except socket.timeout:
        continue
    conn.settimeout(10.0)
    try:
        buf = b""
        while b"\n" not in buf:
            d = conn.recv(1)
            if not d:
                break
            buf += d
        if b"\n" not in buf:
            print("[recv] bad header", flush=True)
            conn.close()
            continue
        name, size = buf.decode().strip().split()
        size = int(size)
        path = os.path.join(OUT, name)
        h = hashlib.md5()
        got = 0
        with open(path, "wb") as f:
            while got < size:
                d = conn.recv(min(65536, size - got))
                if not d:
                    break
                f.write(d)
                h.update(d)
                got += len(d)
        print(f"[recv] {name}: {got}/{size} bytes md5={h.hexdigest()} from {addr[0]}", flush=True)
    except Exception as e:
        print("[recv] error:", e, flush=True)
    finally:
        conn.close()
print("[recv] done", flush=True)
