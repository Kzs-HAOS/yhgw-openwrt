import socket
import struct
import sys

s = socket.socket(socket.AF_INET, socket.SOCK_DGRAM)
s.settimeout(5)
pkt = struct.pack(">H", 1) + b"rtl9607c_test.bin\x00octet\x00"
s.sendto(pkt, ("10.0.0.231", 69))
try:
    data, addr = s.recvfrom(2048)
    if data[:2] == struct.pack(">H", 3):
        print("OK block", struct.unpack(">H", data[2:4])[0], "len", len(data) - 4, "from", addr)
    else:
        print("unexpected", data[:20], addr)
except Exception as exc:
    print("TIMEOUT/ERR", exc)
