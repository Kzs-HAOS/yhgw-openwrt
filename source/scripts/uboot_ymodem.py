#!/usr/bin/env python3
"""用 YMODEM-1K 通过串口把镜像送进 U-Boot 内存（TFTP 受限时的可靠替代）。
用法: python tools/uboot_ymodem.py COM6 dumps/rtl9607c_test.bin 0x80100000
说明: 只会把数据写进内存，不会触碰 Flash。
"""
import os
import sys
import time

import serial

sys.stdout.reconfigure(encoding="utf-8", errors="replace")

SOH, STX, EOT, ACK, NAK, CAN, CRC_CHAR = 0x01, 0x02, 0x04, 0x06, 0x15, 0x18, 0x43


def crc16(data: bytes) -> int:
    crc = 0
    for byte in data:
        crc ^= byte << 8
        for _ in range(8):
            crc = ((crc << 1) ^ 0x1021) & 0xFFFF if crc & 0x8000 else (crc << 1) & 0xFFFF
    return crc


def frame(seq: int, payload: bytes) -> bytes:
    head = STX if len(payload) > 128 else SOH
    payload = payload.ljust(1024 if head == STX else 128, b"\x1a")
    c = crc16(payload)
    return bytes([head, seq & 0xFF, 0xFF - (seq & 0xFF)]) + payload + bytes([c >> 8, c & 0xFF])


def wait_byte(p: serial.Serial, timeout: float) -> int:
    end = time.time() + timeout
    while time.time() < end:
        b = p.read(1)
        if b:
            return b[0]
    return -1


def main() -> int:
    port, path, addr = sys.argv[1], sys.argv[2], sys.argv[3]
    data = open(path, "rb").read()
    name = os.path.basename(path)

    p = serial.Serial(port, 115200, timeout=0.2)
    try:
        p.dtr = False
        p.rts = False
    except Exception:
        pass
    p.reset_input_buffer()
    p.write((f"loady {addr}\r\n").encode())
    p.flush()
    # 先吃掉命令回显，直到出现 'C' 或 NAK 握手字节
    print("等待接收方握手（C）...", flush=True)
    c = -1
    end = time.time() + 30
    while time.time() < end:
        b = p.read(1)
        if not b:
            continue
        if b[0] in (CRC_CHAR, NAK):
            c = b[0]
            break
    if c not in (CRC_CHAR, NAK):
        print(f"握手失败，收到 {c!r}")
        p.close()
        return 1

    header = f"{name}\x00{len(data)}\x00".encode() + b"100644 0 0\x00"
    p.write(frame(0, header))
    p.flush()
    if wait_byte(p, 5) != ACK:
        print("文件头未被确认")
        p.close()
        return 1

    sent = 0
    seq = 1
    blocks = (len(data) + 1023) // 1024
    t0 = time.time()
    while sent < len(data):
        chunk = data[sent:sent + 1024]
        for _ in range(10):
            p.write(frame(seq, chunk))
            p.flush()
            r = wait_byte(p, 3)
            if r == ACK:
                break
            if r == CAN:
                print("传输被取消")
                p.close()
                return 1
        else:
            print(f"第 {seq} 块多次重试失败")
            p.close()
            return 1
        sent += len(chunk)
        seq += 1
        if seq % 32 == 0 or sent == len(data):
            speed = sent / max(time.time() - t0, 0.001) / 1024
            print(f"  {sent}/{len(data)} bytes ({sent*100//len(data)}%) {speed:.1f} KB/s", flush=True)

    p.write(bytes([EOT]))
    p.flush()
    if wait_byte(p, 10) not in (ACK, CRC_CHAR):
        print("EOT 未被确认")
        p.close()
        return 1
    p.write(frame(0, b""))
    p.flush()
    wait_byte(p, 5)
    p.close()
    print(f"完成: {name} -> RAM {addr}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
