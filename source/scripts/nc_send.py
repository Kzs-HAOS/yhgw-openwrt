#!/usr/bin/env python3
"""One-shot TCP file sender: device connects with `nc <pc> <port> > file`."""
import socket
import sys

path = sys.argv[1]
port = int(sys.argv[2]) if len(sys.argv) > 2 else 9101

srv = socket.socket(socket.AF_INET, socket.SOCK_STREAM)
srv.setsockopt(socket.SOL_SOCKET, socket.SO_REUSEADDR, 1)
srv.bind(("0.0.0.0", port))
srv.listen(1)
srv.settimeout(120)
print(f"[send] waiting on :{port} for {path}", flush=True)
conn, addr = srv.accept()
print("[send] from", addr, flush=True)
with open(path, "rb") as f:
    while True:
        d = f.read(65536)
        if not d:
            break
        conn.sendall(d)
conn.shutdown(socket.SHUT_WR)
conn.close()
srv.close()
print("[send] done", flush=True)
