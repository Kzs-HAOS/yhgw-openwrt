#!/usr/bin/env python3
"""极简 TFTP 服务端（读写均可），用于与光猫 U-Boot / Linux 互传固件。
用法: python tools/tftp_server.py --root dumps --ip 10.0.0.231
"""
import argparse
import os
import sys
import time

import tftpy

sys.stdout.reconfigure(encoding="utf-8", errors="replace")


class LoggingTftpServer(tftpy.TftpServer):
    def on_upload_complete(self, file, length, host, remote_filename):
        print(f"[{time.strftime('%H:%M:%S')}] UPLOAD  {host[0]}:{host[1]} -> {remote_filename} ({length} bytes)", flush=True)

    def on_download_complete(self, file, length, host, remote_filename, age):
        print(f"[{time.strftime('%H:%M:%S')}] DOWNLOAD {host[0]}:{host[1]} <- {remote_filename} ({length} bytes)", flush=True)


def main() -> int:
    ap = argparse.ArgumentParser()
    ap.add_argument("--root", default="dumps")
    ap.add_argument("--ip", default="0.0.0.0")
    ap.add_argument("--port", type=int, default=69)
    args = ap.parse_args()

    os.makedirs(args.root, exist_ok=True)
    server = LoggingTftpServer(args.root, dyn_file_func=None)
    print(f"TFTP root={os.path.abspath(args.root)} listen={args.ip}:{args.port}", flush=True)
    server.listen(args.ip, args.port)
    try:
        while True:
            time.sleep(3600)
    except KeyboardInterrupt:
        server.stop(now=True)
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
