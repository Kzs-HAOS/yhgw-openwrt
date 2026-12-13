#!/usr/bin/env bash
set -e
D=/root/openwrt/package/network/config/wifi-kzs
python3 - "$D/Makefile" <<'EOF'
import sys
p = sys.argv[1]
s = open(p).read()
s = s.replace('''$(eval $(call BuildPackage,wifi-kzs))''', '''define Build/Prepare
	mkdir -p $(PKG_BUILD_DIR)
endef

define Build/Compile
endef

$(eval $(call BuildPackage,wifi-kzs))''')
open(p, 'w').write(s)
print(s)
EOF
