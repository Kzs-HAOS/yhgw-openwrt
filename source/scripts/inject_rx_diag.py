#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""
Inject a focused RX-path diagnostic into mgt_handler() so we can see whether
a client's ASSOCREQ frame reaches the driver's management dispatcher and what
SA it carries. This distinguishes:
  (a) frame never reaches mgt_handler (dropped in rx/CAM layer), vs
  (b) frame reaches dispatcher but legal_mgnt_frame rejects, vs
  (c) frame reaches OnAssocReq (existing DIAG assoc ENTER).

Adds (single-line, no embedded newline escapes):
  - after frame_type = GetFrameSubType(pframe); print SA for ASSOCREQ/AUTH
  - around legal_mgnt_frame call in the non-MBSSID branch, print ret
"""
import io, os, shutil, time

SRC = "/root/openwrt/package/kernel/rtl8192cd/src"
SME = os.path.join(SRC, "8192cd_sme.c")
TS = time.strftime("%Y%m%d_%H%M%S")
bak = SME + ".bak_rxdiag_" + TS
shutil.copy2(SME, bak)
print("backup ->", backup:=bak)

s = io.open(SME, encoding="utf-8", errors="replace").read()

# 1) after frame_type assignment in mgt_handler, log ASSOCREQ/AUTH frames
needle = ("\tframe_type = GetFrameSubType(pframe);\n"
          "\tindex = frame_type >> 4;")
assert needle in s, "frame_type needle not found"
repl = ("\tframe_type = GetFrameSubType(pframe);\n"
        "\tif (frame_type == WIFI_ASSOCREQ || frame_type == WIFI_REASSOCREQ || frame_type == WIFI_AUTH)\n"
        "\t\tprintk(\"RXDIAG mgmt type=%d sa=%02x:%02x:%02x:%02x:%02x:%02x\\\\n\", frame_type, sa[0],sa[1],sa[2],sa[3],sa[4],sa[5]);\n"
        "\tindex = frame_type >> 4;")
s = s.replace(needle, repl, 1)
print("injected RXDIAG mgmt frame log")

# 2) in mgt_handler non-MBSSID branch, log legal_mgnt_frame result for assoc
needle2 = ("\t\tif(pstat && pstat->isPMF==0)\n"
           "\t\t\tret=MGNT_LEGAL;\n"
           "\t\telse\n"
           "\t\t\tret = legal_mgnt_frame(priv,pfrinfo);\n"
           "\n"
           "\t\tif(ret == MGNT_LEGAL)")
assert needle2 in s, "legal branch needle not found"
repl2 = ("\t\tif(pstat && pstat->isPMF==0)\n"
         "\t\t\tret=MGNT_LEGAL;\n"
         "\t\telse\n"
         "\t\t\tret = legal_mgnt_frame(priv,pfrinfo);\n"
         "\t\tif (frame_type == WIFI_ASSOCREQ || frame_type == WIFI_REASSOCREQ)\n"
         "\t\t\tprintk(\"RXDIAG legal ret=%d pstat=%d type=%d\\\\n\", ret, (pstat!=0), frame_type);\n"
         "\n"
         "\t\tif(ret == MGNT_LEGAL)")
s = s.replace(needle2, repl2, 1)
print("injected RXDIAG legal result log")

io.open(SME, "w", encoding="utf-8").write(s)
print("DONE")
