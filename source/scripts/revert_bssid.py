import io
p = "/root/openwrt/package/kernel/rtl8192cd/src/8192cd_cfg80211.c"
s = io.open(p, encoding="utf-8", errors="replace").read()
lines = s.split("\n")
out = []
skip = 0
i = 0
while i < len(lines):
    ln = lines[i]
    if "mark_dual: cfg80211 does not pass" in ln:
        # skip from comment start through the two memcpy lines
        out.append("\t/* mark_dual: cfg80211 does not pass info->bssid down, so hostapd's") if False else None
        # find the block: 5 comment lines + 2 memcpy
        skip = 0
        # we are at first comment line; skip until we've passed both memcpy lines
        j = i
        while j < len(lines):
            l2 = lines[j]
            if "memcpy(priv->rtk->wiphy->perm_addr" in l2:
                j += 1
                break
            j += 1
        i = j
        continue
    out.append(ln)
    i += 1
io.open(p, "w", encoding="utf-8").write("\n".join(out))
print("reverted bssid block")
