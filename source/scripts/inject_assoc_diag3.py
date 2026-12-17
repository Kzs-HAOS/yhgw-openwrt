import io
p = "/root/openwrt/package/kernel/rtl8192cd/src/8192cd_sme.c"
s = io.open(p, encoding="utf-8", errors="replace").read()
lines = s.split("\n")
start = 28193 - 1
end = 30420
out = []
cnt = 0
NL = chr(92) + "n"
for i, ln in enumerate(lines):
    out.append(ln)
    if i == start + 1 and ln.strip() == "{":
        out.append('\tprintk("DIAG assoc ENTER" + NL + "", GetAddr2Ptr(pframe));' if False else '\tprintk("DIAG assoc ENTER");')
        cnt += 1
        continue
    if start < i < end:
        stripped = ln.strip()
        indent = ln[:len(ln)-len(ln.lstrip())]
        if stripped == "return FAIL;":
            out.append(indent + 'printk("DIAG assoc RET_FAIL line=%d status=%d", __LINE__, status);')
            cnt += 1
        elif stripped == "goto OnAssocReqFail;":
            out.append(indent + 'printk("DIAG assoc GOTO_FAIL line=%d status=%d disallow=%d", __LINE__, status, assoc_disallowed_status);')
            cnt += 1
        elif stripped == "goto asoc_class2_error;":
            out.append(indent + 'printk("DIAG assoc CLASS2 line=%d status=%d", __LINE__, status);')
            cnt += 1
        elif stripped == "OnAssocReqFail:":
            out.append('\tprintk("DIAG assoc AT_FAIL_LABEL status=%d", status);')
            cnt += 1
io.open(p, "w", encoding="utf-8").write("\n".join(out))
print("inserted", cnt)
