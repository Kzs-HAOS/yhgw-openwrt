#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""
Build a RELEASE rtl8192cd driver from the current diagnostic source.

Two modes:
  A  -> keep DIAG/NDEBUG printks, ONLY add the per_sta_cal NULL guard.
        (safest: preserves the exact behaviour that let the phone associate)
  B  -> A + remove DIAG printks + turn NDEBUG off (clean release).

Both KEEP the functional fixes already present in the diag source:
  list_del -> list_del_init on auth_list and delsta_list
  (this is the change that made the modern phone associate successfully).

The panic fix (both modes):
  per_sta_cal() asoc_list loop had no NULL guard. On station expiry, a freeing
  station leaves asoc_list.next == NULL; next loop iteration dereferences NULL
  at pstat->current_tx_rate (offset 0x49dc) -> BadVA 000049dc,
  Fatal exception in interrupt (per_sta_cal+0xe4 <- expire_timer+0x4ac).
  Fix: while (plist != phead && plist != NULL)

Usage (in WSL):
  python3 build_release_driver.py A
  python3 build_release_driver.py B
"""
import io, os, sys, time, shutil

MODE = (sys.argv[1] if len(sys.argv) > 1 else "A").upper()
assert MODE in ("A", "B"), MODE

SRC = "/root/openwrt/package/kernel/rtl8192cd/src"
SME = os.path.join(SRC, "8192cd_sme.c")
HDR = os.path.join(SRC, "8192cd_headers.h")
TS = time.strftime("%Y%m%d_%H%M%S")

def backup(path):
    b = path + ".bak_rel" + MODE + "_" + TS
    shutil.copy2(path, b)
    print("backup ->", b)

# ---- sme.c ----
backup(SME)
s = io.open(SME, encoding="utf-8", errors="replace").read()

if MODE == "B":
    lines = [ln for ln in s.split("\n") if "DIAG assoc" not in ln]
    s = "\n".join(lines)
    print("removed DIAG printk lines")

needle = "void per_sta_cal(struct rtl8192cd_priv *priv)"
assert needle in s, "per_sta_cal not found"

old = ("\tplist = phead->next;\n"
       "\twhile (plist != phead)\n"
       "\t{\n"
       "\t\tpstat = list_entry(plist, struct stat_info, asoc_list);")
new = ("\tplist = phead->next;\n"
       "\twhile (plist != phead && plist != NULL)\n"
       "\t{\n"
       "\t\tpstat = list_entry(plist, struct stat_info, asoc_list);")

# only patch the per_sta_cal function (first occurrence after needle)
start = s.find(needle)
window = s[start:start + 2500]
if old in window:
    s = s[:start] + s[start:].replace(old, new, 1)
    print("added NULL guard to per_sta_cal loop")
else:
    # already patched?
    if "while (plist != phead && plist != NULL)" in window:
        print("NULL guard already present in per_sta_cal")
    else:
        idx = window.find("while (plist != phead)")
        print("WARN could not match loop; idx=", idx)
        print(repr(window[max(0, idx-80):idx+140]))
        sys.exit(2)

io.open(SME, "w", encoding="utf-8").write(s)

# ---- headers.h ----
if MODE == "B":
    backup(HDR)
    h = io.open(HDR, encoding="utf-8", errors="replace").read()
    out = []
    for ln in h.split("\n"):
        st = ln.strip()
        if st.startswith("#define NDEBUG(fmt") and "printk" in ln:
            ln = "//" + ln
        elif st.startswith("//#define NDEBUG(fmt") and "{ }" in ln:
            ln = ln.replace("//", "", 1)
        out.append(ln)
    io.open(HDR, "w", encoding="utf-8").write("\n".join(out))
    print("NDEBUG turned off")

print("MODE %s prepared. Now compile." % MODE)
