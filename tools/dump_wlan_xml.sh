#!/bin/bash
python3 - <<'EOF'
p='/mnt/c/Users/Km070/Documents/Trae-CN/temp_20261204_01/dumps/mtd/mtd3_config.bin'
d=open(p,'rb').read()
start=0x23a000; end=0x23d800
s=d[start:end]
txt=''.join(chr(b) if 32<=b<127 else ('\n' if b==0 else '.') for b in s)
# 压缩连续空行
import re
txt=re.sub(r'\n{2,}','\n',txt)
print(txt[:12000])
EOF
