import shutil

paths = [
    r"/root/argon_fetch/luci-theme-argon-master/root/usr/share/ucode/luci/argon-palette.uc",
]
old = "import { pow } from 'math';"
new = "function pow(x, y) { return x ** y; }"
for p in paths:
    s = open(p, encoding="utf-8").read()
    if old in s:
        shutil.copyfile(p, p + ".orig")
        s = s.replace(old, new)
        open(p, "w", encoding="utf-8").write(s)
        print("PATCHED", p)
    else:
        print("NO_MATCH", p, "already patched?" if new in s else "UNEXPECTED")
    print("  line3:", open(p, encoding="utf-8").read().splitlines()[2])
