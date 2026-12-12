#!/usr/bin/env python3
"""精简 TFTP 服务端（RFC1350，支持 RRQ/WRQ，忽略选项），避免 tftpy 在 Windows 下的崩溃。
用法: python tools/tftp_min.py --root dumps --ip 10.0.0.231
"""
import argparse
import os
import socket
import struct
import sys
import time

sys.stdout.reconfigure(encoding="utf-8", errors="replace")

OP_RRQ, OP_WRQ, OP_DATA, OP_ACK, OP_ERROR = 1, 2, 3, 4, 5


def log(msg: str) -> None:
    print(f"[{time.strftime('%H:%M:%S')}] {msg}", flush=True)


def parse_req(pkt: bytes):
    op = struct.unpack(">H", pkt[:2])[0]
    parts = pkt[2:].split(b"\x00")
    return op, parts[0].decode(errors="replace"), (parts[1] or b"octet").decode(errors="replace")


def send_file(root: str, name: str, peer, block_size=512) -> None:
    path = os.path.join(root, os.path.basename(name))
    if not os.path.isfile(path):
        s = socket.socket(socket.AF_INET, socket.SOCK_DGRAM)
        s.sendto(struct.pack(">HH", OP_ERROR, 1) + b"File not found\x00", peer)
        s.close()
        log(f"RRQ miss {name}")
        return
    data = open(path, "rb").read()
    s = socket.socket(socket.AF_INET, socket.SOCK_DGRAM)
    s.settimeout(2.0)
    total = len(data)
    sent = 0
    blk = 1
    try:
        while True:
            chunk = data[sent:sent + block_size]
            pkt = struct.pack(">HH", OP_DATA, blk & 0xFFFF) + chunk
            for _ in range(6):
                s.sendto(pkt, peer)
                try:
                    resp, addr = s.recvfrom(1024)
                except socket.timeout:
                    continue
                except ConnectionResetError:
                    continue
                if resp[:2] == struct.pack(">H", OP_ERROR):
                    log(f"RRQ aborted {name}")
                    return
                if struct.unpack(">H", resp[2:4])[0] == (blk & 0xFFFF):
                    break
            else:
                log(f"RRQ timeout {name} at block {blk}")
                return
            sent += len(chunk)
            blk += 1
            if len(chunk) < block_size:
                break
        log(f"RRQ done {name} {sent}/{total} bytes from {peer[0]}")
    finally:
        s.close()


def recv_file(root: str, name: str, peer, block_size=512) -> None:
    path = os.path.join(root, os.path.basename(name))
    os.makedirs(os.path.dirname(path), exist_ok=True)
    s = socket.socket(socket.AF_INET, socket.SOCK_DGRAM)
    s.settimeout(3.0)
    total = 0
    expected = 1
    f = open(path, "wb")
    try:
        s.sendto(struct.pack(">HH", OP_ACK, 0), peer)
        while True:
            pkt, addr = s.recvfrom(65536)
            if pkt[:2] != struct.pack(">H", OP_DATA):
                continue
            blk = struct.unpack(">H", pkt[2:4])[0]
            if blk == expected:
                f.write(pkt[4:])
                total += len(pkt) - 4
                s.sendto(struct.pack(">HH", OP_ACK, blk), peer)
                if len(pkt) - 4 < block_size:
                    break
                expected = (expected + 1) & 0xFFFF
            else:
                s.sendto(struct.pack(">HH", OP_ACK, blk), peer)
        log(f"WRQ done {name} {total} bytes from {peer[0]}")
    finally:
        f.close()
        s.close()


def main() -> int:
    ap = argparse.ArgumentParser()
    ap.add_argument("--root", default="dumps")
    ap.add_argument("--ip", default="0.0.0.0")
    ap.add_argument("--port", type=int, default=69)
    args = ap.parse_args()
    os.makedirs(args.root, exist_ok=True)

    sock = socket.socket(socket.AF_INET, socket.SOCK_DGRAM)
    sock.bind((args.ip, args.port))
    log(f"TFTP listening {args.ip}:{args.port} root={os.path.abspath(args.root)}")
    while True:
        try:
            pkt, peer = sock.recvfrom(4096)
        except ConnectionResetError:
            continue
        try:
            op, name, mode = parse_req(pkt)
        except Exception:  # noqa: BLE001
            continue
        log(f"{'RRQ' if op == OP_RRQ else 'WRQ'} {name} mode={mode} from {peer[0]}:{peer[1]}")
        try:
            if op == OP_RRQ:
                send_file(args.root, name, peer)
            elif op == OP_WRQ:
                recv_file(args.root, name, peer)
        except Exception as exc:  # noqa: BLE001
            log(f"session error: {exc}")


if __name__ == "__main__":
    raise SystemExit(main())
