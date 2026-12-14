#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""
友华 YHGW (RTL9607C) 免 TTL 一键刷入 OpenWrt
================================================
从纯原厂系统、telnet 已开启的状态开始，全自动完成：
  1) 把 PC 网卡设成与原厂同网段（IP/掩码可自行配置）
  2) 起本地 HTTP 服务供设备 wget
  3) telnet 登录原厂 root shell (admin/TeleCom_1234)
  4) 把 kernel/root 固定写进 r0(k0/r0)，overlay 写 mtd8，切到 r0 启动
     （r1 分区在内核里只有 6M，装不下 6.3M 的 root.bin，不可写 r1）
  5) 校验 -> 切槽 -> 重启 -> 进入 OpenWrt
  6) 原厂槽保留作回滚

【网段怎么自己调】三种方式，优先级：命令行参数 > flash_config.json > 脚本默认值
  方式1（改脚本）：编辑下方 DEFAULT_NET 字典里的值。
  方式2（配置文件，推荐）：在 tools/ 目录放 flash_config.json，内容例如：
        {
          "pc_ip": "192.168.1.231",
          "netmask": "255.255.255.0",
          "device_ip": "192.168.1.1",
          "server_ip": "192.168.1.231",
          "device_ips": ["192.168.1.1", "192.168.1.29"]
        }
      pc_ip=PC 要设的地址；device_ip=设备 telnet 地址（留空自动探测）；
      server_ip=设备 wget 时访问的 PC 地址（留空自动等于 pc_ip）；
      device_ips=自动探测候选列表。
  方式3（命令行）：见下方"用法"。
  不确定当前用哪套配置时：python one_click_flash.py --show-config （打印后退出）。

前置条件（脚本无法自动完成，需人工先做）：
  - 设备已恢复纯原厂，且 telnet 已开启：
      浏览器开 http://<设备IP>/bd/modify_hide.asp 勾选"启用telnet"
      （或从串口执行 iptables -F telnet_account）
  - 设备与 PC 必须在同一网段。默认设备 10.0.0.29、PC 10.0.0.231。
      若设备是出厂默认 192.168.1.1：先把 PC 设成 192.168.1.x，再配置
      device_ip=192.168.1.1、server_ip=192.168.1.x（即 PC 自己的地址）。
      注意：出厂默认 br0=192.168.1.1 时，真机是靠串口给 br0 加同段别名
      10.0.0.250 才打通的；本脚本不含"给设备加别名"步骤，因此仅适用于
      设备已有一个与 PC 同网段地址的场景。
  - telnet 账号必须是 admin / TeleCom_1234，且一次登录成功
    （连续错密码会锁 IP，脚本不会试错，锁定需串口 rm -f /var/telnetd.lock.*）
  - PC 用网线直连设备 LAN 口

用法：
  python one_click_flash.py --show-config              # 打印当前网段配置后退出
  python one_click_flash.py                            # 全自动（默认 10.0.0.x 段）
  python one_click_flash.py --pc-ip 192.168.1.231 --ip 192.168.1.1
                                                       # 自定义网段：PC IP + 设备 IP
                                                       # （server_ip 自动跟随 pc_ip）
  python one_click_flash.py --no-setip --pc-ip 192.168.1.5 --ip 192.168.1.1
                                                       # PC IP 已手动设好，不改网卡
  python one_click_flash.py --server-ip 10.0.0.5        # 单独指定设备下载镜像的源 IP
  python one_click_flash.py --netmask 255.255.0.0       # 自定义掩码
  python one_click_flash.py --nic "以太网"               # 指定 PC 网卡名（用于设 IP）
  python one_click_flash.py --rollback                  # 只切回原厂槽（不刷镜像）

作者: Kzs-HAOS/yhgw-openwrt 项目
"""
import argparse, hashlib, http.server, ipaddress, json, os, socket, socketserver, subprocess, sys, threading, time
from pathlib import Path

sys.stdout.reconfigure(encoding="utf-8", errors="replace")

# ---------- 网段配置（默认值；可被 flash_config.json / 命令行覆盖）----------
DEFAULT_NET = {
    "pc_ip":      "10.0.0.231",   # PC 网卡 IP（自动设 IP 时用）
    "netmask":    "255.255.255.0",
    "device_ip":  "",             # 设备 telnet IP；留空 = 自动探测
    "server_ip":  "",             # 设备 wget 镜像的源 IP；留空 = 自动等于 pc_ip
    "device_ips": ["10.0.0.29", "10.0.0.250", "192.168.1.1", "10.0.0.1"],  # 探测候选
}

# 固定写 r0(k0/r0 = mtd4/mtd5)！
# 原因(2026-12-13 真机确认)：内核 DTS 里 r1=mtd7 只有 6M(@0x1b00000)，
# 而 root.bin 是 6.3M(0x64e000)，刷 r1 会导致 squashfs 越界挂载失败
# (`VFS: Unable to mount root fs on 31:7` panic 循环)。r0=mtd5 才是完整 15M。
# U-Boot 环境变量 mtdparts1 虽声称 r1=15M，但与内核 DTS 不一致，不可信。
SLOTS = {
    0: {"kernel": "/dev/mtd4", "root": "/dev/mtd5", "name": "k0/r0"},
}
TARGET_SLOT = 0  # 始终写 r0 并从 r0 启动
# overlay (rootfs_data) 固定 mtd8，与活动槽无关
OVERLAY_MTD = "/dev/mtd8"

TELNET_USER = "admin"
TELNET_PASS = "TeleCom_1234"
HTTP_PORT   = 8000

HERE = Path(__file__).resolve().parent
CONFIG_FILE = HERE / "flash_config.json"
PKG_DIR = HERE.parent / "firmware"   # 正式刷机包目录（kernel/root/overlay + FLASH_GUIDE）
FILES = {
    "kernel": "kernel.bin",
    "root":   "root.bin",
    "overlay":"overlay_ext4_clean.img",
}
MD5 = {  # 发布包 MD5（2026-12-14 更新：root.bin 注入 usbmountd 修复 + 5G WiFi 启用）
    "kernel.bin":            "c2eebafc9dd9431b9cfbf55ba9739a85",
    "root.bin":              "60977b101a9e8d59c246b0b15f58e64b",
    "overlay_ext4_clean.img":"7948da6dbc74b5449277c33ed655c17e",
}

def log(msg): print(f"[*] {msg}", flush=True)
def ok(msg):  print(f"[+] {msg}", flush=True)
def err(msg): print(f"[!] {msg}", flush=True)
def die(msg): err(msg); sys.exit(1)

def _lastnum(text):
    """从 nv getenv 输出里取最后出现的 0/1（兼容前导提示符与回显）。"""
    nums = [c for c in text if c in "01"]
    return nums[-1] if nums else "?"

def valid_ip(s):
    try:
        ipaddress.IPv4Address(s)
        return True
    except Exception:
        return False

def load_net_config():
    """默认值 <- flash_config.json <- 命令行（命令行在 main 里覆盖）。"""
    net = dict(DEFAULT_NET)
    net["device_ips"] = list(DEFAULT_NET["device_ips"])
    if CONFIG_FILE.exists():
        try:
            data = json.loads(CONFIG_FILE.read_text(encoding="utf-8"))
            for k in ("pc_ip", "netmask", "device_ip", "server_ip", "device_ips"):
                if k in data:
                    net[k] = data[k]
            ok(f"已加载网段配置文件: {CONFIG_FILE}")
        except Exception as e:
            die(f"网段配置文件解析失败 {CONFIG_FILE}: {e}")
    return net

def md5(path):
    h = hashlib.md5()
    with open(path, "rb") as f:
        for chunk in iter(lambda: f.read(1 << 20), b""): h.update(chunk)
    return h.hexdigest()

# ---------------- PC 网卡设置 ----------------
def set_pc_ip(nic, ip, mask):
    """Windows: netsh interface ip set address；失败不致命，提示手动。"""
    if os.name != "nt":
        log(f"非 Windows，跳过自动设 IP；请手动把网卡设成 {ip} {mask}")
        return
    cmd = ["netsh", "interface", "ip", "set", "address",
           f"name={nic}", "static", ip, mask, "none", "none"]
    try:
        r = subprocess.run(cmd, capture_output=True, text=True, timeout=20)
        if r.returncode == 0:
            ok(f"PC 网卡 {nic} 已设为 {ip} {mask}")
        else:
            err(f"自动设 IP 失败: {r.stdout.strip()} {r.stderr.strip()}")
            err(f"请手动把网卡 {nic} 设为 {ip} {mask} 后重试")
    except Exception as e:
        err(f"自动设 IP 异常: {e}")

# ---------------- HTTP 服务 ----------------
class QuietHandler(http.server.SimpleHTTPRequestHandler):
    def log_message(self, *a): pass

class _ReuseTCPServer(socketserver.TCPServer):
    allow_reuse_address = True   # 必须在 bind 之前设为类属性，否则重跑会 "Address already in use"

def start_http():
    handler = lambda *a, **k: QuietHandler(*a, directory=str(PKG_DIR), **k)
    srv = _ReuseTCPServer(("0.0.0.0", HTTP_PORT), handler)
    th = threading.Thread(target=srv.serve_forever, daemon=True); th.start()
    ok(f"HTTP 服务已启动 :{HTTP_PORT} -> {PKG_DIR}")
    return srv

# ---------------- Telnet 客户端 ----------------
class Tel:
    def __init__(self, host, port=23, timeout=3):
        self.s = socket.socket(); self.s.settimeout(timeout)
        self.s.connect((host, port))
    def rd(self, sec, marker=None):
        self.s.settimeout(0.25); out = b""; end = time.time() + sec
        while time.time() < end:
            try:
                d = self.s.recv(65536)
                if not d: break
                out += d
            except socket.timeout: pass
            except Exception: break
            if marker and marker.encode() in out: break
        return out.decode("utf-8", "replace")
    def cmd(self, c, sec=1.5, marker=None):
        self.s.sendall((c + "\r\n").encode()); time.sleep(0.15)
        return self.rd(sec, marker)
    def close(self): self.s.close()

def telnet_login(host):
    log(f"telnet 连接 {host}:23 ...")
    t = Tel(host)
    b = t.rd(1.0)
    if "error three" in b.lower():
        die("telnet 被锁定：串口执行 rm -f /var/telnetd.lock.* 后重试（脚本不试错密码）")
    t.s.sendall((TELNET_USER + "\r\n").encode()); time.sleep(0.4); t.rd(0.6)
    t.s.sendall((TELNET_PASS + "\r\n").encode()); time.sleep(1.0)
    r = t.rd(1.0)
    # 只认明确的失败标志，避免 shell banner 里含 "error" 字样时误判
    if any(k in r.lower() for k in ("login incorrect", "error three", "login failed")):
        t.close(); die(f"telnet 登录失败: {r[-200:]!r}（admin/TeleCom_1234，勿试错）")
    sync = t.cmd("echo _READY_", 1.2, marker="_READY_")
    if "_READY_" not in sync:
        t.close(); die(f"拿不到 shell 提示符: {sync[-200:]!r}")
    ok("telnet root shell 已就绪")
    return t

def detect_device(candidates):
    for ip in candidates:
        try:
            t = Tel(ip, timeout=1)
            t.rd(0.5); t.close()
            log(f"探测到开放 23 端口: {ip}")
            return ip
        except Exception:
            continue
    return None

# ---------------- 刷机主流程 ----------------
def run_cmd_expect(t, cmd, expect=None, sec=8):
    out = t.cmd(cmd, sec=sec, marker=expect)
    return out

def flash(t, device_ip, server_ip):
    # 1. 环境确认
    out = t.cmd("id", 1.2)
    if "uid=0" not in out:
        die(f"没有 root 权限: {out[-200:]!r}")
    ok("确认 uid=0 root shell")

    mtd = t.cmd("cat /proc/mtd", 2.0)
    for need in ["mtd4", "mtd5", "mtd8"]:
        if need not in mtd:
            err(f"/proc/mtd 里没看到 {need}，分区布局可能不同，请人工确认！")
    log("当前 MTD 表:\n" + "\n".join(l for l in mtd.splitlines() if "mtd" in l)[:800])

    # 2. 读取当前槽(仅作信息展示) —— 始终写 r0，不写 r1
    active_out = t.cmd("nv getenv sw_active", 2.0)
    active = None
    for line in active_out.splitlines():
        s = line.strip()
        if s.isdigit() and s in ("0", "1"):
            active = int(s)
    target = TARGET_SLOT  # 0：固定写 r0 并从 r0 启动
    slot = SLOTS[target]
    ok(f"(信息) 当前 sw_active={active}。本脚本固定写入 r0(k0/r0) 并从 r0 启动："
       f"r1 分区只有 6M 装不下 6.3M 的 root.bin，刷 r1 会变砖。"
       f" kernel={slot['kernel']}, root={slot['root']}")

    # 3. 解锁 telnet 锁文件 + 清 /tmp（下载文件无扩展名，清理规则须匹配 /tmp/ow-*）
    t.cmd("rm -f /var/telnetd.lock.*", 1.0)
    t.cmd("rm -f /tmp/ow-kernel /tmp/ow-root /tmp/ow-overlay", 1.0)

    # 4. 传镜像（下载源 IP 可独立指定，默认 = PC_IP）
    for key, fname in FILES.items():
        url = f"http://{server_ip}:{HTTP_PORT}/{fname}"
        log(f"设备 wget {url} ...")
        out = t.cmd(f"wget {url} -O /tmp/ow-{key}", sec=40)
        # 校验靠设备 md5sum（原厂 busybox 有 md5sum）
        chk = t.cmd(f"md5sum /tmp/ow-{key}", sec=6)
        got = ""
        for token in chk.split():
            if len(token) == 32 and all(c in "0123456789abcdef" for c in token):
                got = token; break
        expect = MD5[fname]
        if got and got == expect:
            ok(f"{fname} MD5 校验通过 ({got})")
        else:
            err(f"{fname} MD5 不符: 期望 {expect}, 得到 {got or chk[-120:]!r}")
            die("镜像传输出错，已中止，未写 Flash。请检查 HTTP 服务、网线、server_ip 是否与 PC 实际 IP 一致。")

    # 5. 写 Flash（k/root 固定写 r0，overlay 固定 mtd8）
    log("写 kernel -> " + slot["kernel"])
    t.cmd(f"flash_erase {slot['kernel']} 0 0", sec=25)
    t.cmd(f"cat /tmp/ow-kernel > {'/dev/mtdblock' + slot['kernel'][-1]}", sec=30)
    log("写 root -> " + slot["root"])
    t.cmd(f"flash_erase {slot['root']} 0 0", sec=25)
    t.cmd(f"cat /tmp/ow-root > {'/dev/mtdblock' + slot['root'][-1]}", sec=30)
    log("写 overlay -> " + OVERLAY_MTD)
    t.cmd(f"flash_erase {OVERLAY_MTD} 0 0", sec=25)
    t.cmd(f"cat /tmp/ow-overlay > {'/dev/mtdblock' + OVERLAY_MTD[-1]}", sec=30)
    ok("三个镜像已写入（kernel/root/overlay）")

    # 6. 校验（cmp：报 EOF on /tmp/ow-* 即镜像全长与 Flash 前 N 字节一致）
    #    校验失败必须中止，绝不带着坏镜像切槽重启（否则变砖）。
    for key, blk in [("kernel", slot["kernel"]), ("root", slot["root"])]:
        cmp = t.cmd(f"cmp /tmp/ow-{key} /dev/mtdblock{blk[-1]}", sec=12)
        if "EOF" in cmp and "differ" not in cmp.lower():
            ok(f"{key} 写入校验通过 (cmp 报 EOF = 镜像全长一致)")
        else:
            die(f"{key} 写入校验失败: {cmp[-160:]!r}。未切槽、未重启，Flash 保持原状，"
                f"请检查写入步骤后重试；如已写坏请用备份恢复。")

    # 7. 切槽 + 重启（与真机验证方案一致：commit/active/tryactive 三个变量都设）
    log(f"切槽到 r0 (sw_active=0/sw_commit=0/sw_tryactive=2) 并重启 ...")
    t.cmd(f"nv setenv sw_active {target}", sec=3)
    t.cmd(f"nv setenv sw_commit {target}", sec=3)
    t.cmd("nv setenv sw_tryactive 2", sec=3)
    act2 = t.cmd("nv getenv sw_active", 2.0)
    cmt2 = t.cmd("nv getenv sw_commit", 2.0)
    ok(f"确认 sw_active={_lastnum(act2)} sw_commit={_lastnum(cmt2)}")
    t.cmd("sync", 2.0)
    t.cmd("reboot", sec=3)   # 真机验证用 reboot；原厂 busybox 未验证 -f 参数，不用
    ok("已下发 reboot。设备将引导进 OpenWrt（约 1-2 分钟）")

def rollback(t):
    log("回滚：切回原厂槽 k1/r1 (sw_active=1 sw_commit=1) 并重启")
    t.cmd("nv setenv sw_active 1", sec=3)
    t.cmd("nv setenv sw_commit 1", sec=3)
    t.cmd("sync", 2.0)
    t.cmd("reboot", sec=3)
    ok("已下发 reboot，将切回原厂系统")

def main():
    ap = argparse.ArgumentParser(description="友华 YHGW 免 TTL 一键刷入 OpenWrt")
    ap.add_argument("--pc-ip", help="PC 网卡 IP（自动设 IP 时用；默认见 DEFAULT_NET）")
    ap.add_argument("--netmask", help="子网掩码（默认 255.255.255.0）")
    ap.add_argument("--ip", help="设备 telnet IP（默认自动探测）")
    ap.add_argument("--server-ip", help="设备 wget 镜像的源 IP（默认自动 = pc_ip）")
    ap.add_argument("--device-ips", help="自动探测候选，逗号分隔，覆盖默认列表")
    ap.add_argument("--nic", default="以太网", help="PC 网卡名（用于设 IP，Windows）")
    ap.add_argument("--no-setip", action="store_true", help="不自动设 PC 网卡 IP")
    ap.add_argument("--rollback", action="store_true", help="只切回原厂槽")
    ap.add_argument("--show-config", action="store_true", help="打印当前网段配置后退出")
    args = ap.parse_args()

    # 合并配置：默认 <- flash_config.json <- 命令行
    net = load_net_config()
    if args.pc_ip:      net["pc_ip"] = args.pc_ip
    if args.netmask:    net["netmask"] = args.netmask
    if args.ip:         net["device_ip"] = args.ip
    if args.server_ip:  net["server_ip"] = args.server_ip
    if args.device_ips: net["device_ips"] = [s.strip() for s in args.device_ips.split(",") if s.strip()]

    pc_ip     = net["pc_ip"]
    netmask   = net["netmask"]
    server_ip = net["server_ip"] or pc_ip        # 关键：默认跟随 pc_ip，不再写死 10.0.0.231
    device_ip = net["device_ip"].strip() if isinstance(net["device_ip"], str) else net["device_ip"]
    candidates = net["device_ips"]

    # 配置自检
    for label, val in (("pc_ip", pc_ip), ("netmask", netmask), ("server_ip", server_ip)):
        if not valid_ip(val):
            die(f"网段配置 {label}={val!r} 不是合法 IPv4 地址，请检查/修改 tools/flash_config.json 或用命令行参数覆盖")
    if device_ip and not valid_ip(device_ip):
        die(f"设备 IP device_ip={device_ip!r} 不合法")
    if pc_ip == device_ip:
        die(f"PC IP 与设备 IP 相同（{pc_ip}），无法通信，请改成同段不同地址")

    # 打印最终网段配置（让用户确认）
    print("=" * 60)
    print(" 当前网段配置（命令行 > flash_config.json > 脚本默认）")
    print("=" * 60)
    print(f"  PC 网卡 IP   : {pc_ip}")
    print(f"  子网掩码     : {netmask}")
    print(f"  设备 IP      : {device_ip or '自动探测'}")
    print(f"  下载源 IP    : {server_ip}  (设备 wget 访问这个地址)")
    print(f"  探测候选     : {', '.join(candidates)}")
    print(f"  HTTP 端口    : {HTTP_PORT}")
    print("=" * 60)
    if args.show_config:
        ok("以上为当前生效配置；可编辑 tools/flash_config.json 或用命令行参数调整。")
        return

    if not args.rollback:
        # 检查发布包
        for key, fname in FILES.items():
            p = PKG_DIR / fname
            if not p.exists():
                die(f"缺少镜像文件: {p}")
            h = md5(p)
            if h != MD5[fname]:
                die(f"{fname} MD5 不符（本地 {h} / 预期 {MD5[fname]}），请重新下载发布包")
            ok(f"发布包 {fname} 完整 ({p.stat().st_size} B)")

    if not args.no_setip:
        set_pc_ip(args.nic, pc_ip, netmask)
        time.sleep(1)

    target_ip = device_ip or detect_device(candidates)
    if not target_ip:
        die("没找到开放 telnet 的原厂设备。请确认：网线连接、设备 IP 在 "
            + ", ".join(candidates) + " 中、telnet 已开启；或用 --ip / flash_config.json 指定。")
    ok(f"目标设备: {target_ip}")

    if not args.rollback:
        start_http()
        ok(f"设备将从 http://{server_ip}:{HTTP_PORT}/ 下载镜像（确认设备能访问该地址）")

    t = telnet_login(target_ip)
    try:
        if args.rollback:
            rollback(t)
        else:
            flash(t, target_ip, server_ip)
    finally:
        t.close()

    print("=" * 60)
    if not args.rollback:
        print(" 刷入完成。验证：")
        print("  - PC 网卡改回 192.168.1.x/24，浏览器开 http://192.168.1.1")
        print("  - 手机连 WiFi 'kzs' 应能自动拿 IP 上网（已内置 DHCP）")
        print("  - 回滚：python one_click_flash.py --rollback")
    print("=" * 60)

if __name__ == "__main__":
    main()
