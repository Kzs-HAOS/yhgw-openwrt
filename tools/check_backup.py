#!/usr/bin/env python3
import os

D = os.path.join(os.path.dirname(__file__), "..", "dumps", "flash_backup")
EXPECT = {
    "mtd0.bin": 0xC0000,
    "mtd1.bin": 0x20000,
    "mtd2.bin": 0x20000,
    "mtd3.bin": 0x300000,
    "mtd4.bin": 0x400000,
    "mtd5.bin": 0xF00000,
    "mtd6.bin": 0x400000,
    "mtd7.bin": 0xF00000,
    "mtd8.bin": 0x800000,
    "mtd9.bin": 0x800000,
    "mtd10.bin": 0x4100000,
}
for name, size in EXPECT.items():
    p = os.path.join(D, name)
    real = os.path.getsize(p)
    print(f"{name}: {real} {'OK' if real == size else 'SIZE-MISMATCH'}")

for name in ("mtd1.bin", "mtd2.bin"):
    data = open(os.path.join(D, name), "rb").read()
    print(name, "bootcmd=", b"bootcmd" in data, "sw_active=", b"sw_active" in data)

boot = open(os.path.join(D, "mtd0.bin"), "rb").read()
i = boot.find(bytes.fromhex("27051956"))
print("mtd0 uImage magic at", hex(i) if i >= 0 else "none")
