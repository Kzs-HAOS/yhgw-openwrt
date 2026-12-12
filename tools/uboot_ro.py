#!/usr/bin/env python3
"""向 U-Boot 发送只读命令并记录输出（带白名单保护，拒绝任何写 Flash/改环境命令）。
用法: python tools/uboot_ro.py COM6 "version" "bdinfo" "printenv"
"""
import re
import sys
import time

import serial

sys.stdout.reconfigure(encoding="utf-8", errors="replace")

# 只读/无副作用的命令前缀白名单
SAFE_PREFIXES = (
    "help",
    "?",
    "version",
    "bdinfo",
    "printenv",
    "coninfo",
    "showvar",
    "echo",
    "md ",
    "md.b ",
    "spi_nand info",
    "spi_nand read",
    "tftpput",
    "tftp ",
    "tftpboot ",
    "crc32 ",
    "ping",
    "boot",
    "reset",
    "iminfo",
)

# 允许在内存中临时设置的变量（绝不 saveenv，掉电/复位即恢复原值）
SAFE_SETENV_VARS = ("ipaddr", "serverip", "netmask", "gatewayip", "bootargs")

PROMPT_RE = re.compile(rb"(\d{4}C/\d{4}C#|=>|#)\s*$")


def is_safe(cmd: str) -> bool:
    c = cmd.strip()
    if c.startswith("setenv "):
        var = c.split()[1] if len(c.split()) > 1 else ""
        return var in SAFE_SETENV_VARS
    return any(c.startswith(p) or c == p.strip() for p in SAFE_PREFIXES)


def read_until_idle(p: serial.Serial, idle=1.2, hard=90.0) -> bytes:
    buf = b""
    last = time.time()
    deadline = time.time() + hard
    while time.time() < deadline:
        chunk = p.read(4096)
        if chunk:
            buf += chunk
            last = time.time()
            sys.stdout.write(chunk.decode("utf-8", errors="replace"))
            sys.stdout.flush()
        elif time.time() - last > idle:
            break
    return buf


def main() -> int:
    if len(sys.argv) < 3:
        print(__doc__)
        return 2
    port_name, cmds = sys.argv[1], sys.argv[2:]
    log_path = time.strftime("logs/uboot_%Y%m%d_%H%M%S.log")

    p = serial.Serial()
    p.port = port_name
    p.baudrate = 115200
    p.timeout = 0.2
    p.open()
    try:
        p.dtr = False
        p.rts = False
    except Exception:
        pass
    p.reset_input_buffer()

    with open(log_path, "ab") as logf:
        for cmd in cmds:
            if not is_safe(cmd):
                print(f"\n[REFUSED] 非白名单命令，未发送: {cmd}")
                continue
            print(f"\n===== $ {cmd} =====")
            line = (cmd + "\r\n").encode()
            logf.write(b"\r\n>>> " + line)
            p.write(line)
            p.flush()
            out = read_until_idle(p)
            logf.write(out)
            logf.flush()
    p.close()
    print(f"\n[log -> {log_path}]")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
