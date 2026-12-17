import io
p = "/root/openwrt/package/kernel/rtl8192cd/src/8192cd_sme.c"
s = io.open(p, encoding="utf-8", errors="replace").read()
lines = s.split("\n")
start = 28193 - 1
end = 30416
out = []
cnt = 0
for i, ln in enumerate(lines):
    out.append(ln)
    if i == start + 1 and ln.strip() == "{":
        out.append('\tpanic_printk("DIAG assoc ENTER");')
        cnt += 1
        continue
    if start < i < end:
        stripped = ln.strip()
        indent = ln[:len(ln)-len(ln.lstrip())]
        if stripped == "return FAIL;":
            out.append(indent + 'panic_printk("DIAG assoc silentFAIL");')
            out.append(indent + 'panic_printk("%d", __LINE__);')
            cnt += 2
        elif stripped in ("goto OnAssocReqFail;", "goto asoc_class2_error;"):
            tag = stripped.replace(";", "").replace("goto ", "")
            out.append(indent + 'panic_printk("DIAG assoc ' + tag + '");')
            out.append(indent + 'panic_printk("%d", __LINE__);')
            cnt += 2
io.open(p, "w", encoding="utf-8").write("\n".join(out))
print("inserted", cnt, "diag lines")
