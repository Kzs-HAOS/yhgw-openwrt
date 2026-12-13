#!/usr/bin/env python3
"""解析 uImage 头，导出内核压缩载荷，提取内嵌 DTB（若存在）。"""
import lzma
import os
import struct
import sys


def main(paths):
    for p in paths:
        data = open(p, "rb").read()
        magic = struct.unpack(">I", data[0:4])[0]
        if magic != 0x27051956:
            print(f"{p}: not uImage (magic {magic:#x})")
            continue
        hcrc, timestamp, size, load, entry, dcrc = struct.unpack(">IIIIII", data[4:28])
        os_, arch, typ, comp = data[28], data[29], data[30], data[31]
        name = data[32:64].split(b"\x00")[0].decode("latin1")
        print(f"{p}\n  name={name!r} size={size} load={load:#x} entry={entry:#x} "
              f"os={os_} arch={arch} type={typ} comp={comp} dcrc={dcrc:#x}")
        payload = data[64:64 + size]
        out_dir = "build/unpacked"
        os.makedirs(out_dir, exist_ok=True)
        base = os.path.splitext(os.path.basename(p))[0]
        if comp == 3:  # LZMA
            try:
                dec = lzma.decompress(payload, format=lzma.FORMAT_ALONE)
            except Exception as exc:  # noqa: BLE001
                print(f"  lzma fail: {exc}")
                continue
            kp = os.path.join(out_dir, base + ".vmlinux")
            open(kp, "wb").write(dec)
            print(f"  decompressed -> {kp} ({len(dec)} bytes)")
            idx = dec.find(b"\xd0\x0d\xfe\xed")
            if idx >= 0:
                print(f"  FDT magic at offset {idx:#x}")
            dtb_idx = dec.find(b"DTB_MAGIC")
            print(f"  'DTB_MAGIC' string at {dtb_idx}")
        else:
            print(f"  unsupported compression {comp}")


if __name__ == "__main__":
    main(sys.argv[1:])
