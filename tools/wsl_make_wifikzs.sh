#!/usr/bin/env bash
set -e
D=/root/openwrt/package/network/config/wifi-kzs
mkdir -p "$D/files"
cat > "$D/Makefile" <<'EOF'
include $(TOPDIR)/rules.mk

PKG_NAME:=wifi-kzs
PKG_VERSION:=1.0
PKG_RELEASE:=1

include $(INCLUDE_DIR)/package.mk

define Package/wifi-kzs
  SECTION:=net
  CATEGORY:=Network
  TITLE:=kzs / kzs-5g AP startup for rtl8192cd
  DEPENDS:=+kmod-rtl8192cd +wpad-basic-mbedtls
endef

define Package/wifi-kzs/install
	$(INSTALL_DIR) $(1)/etc/init.d
	$(INSTALL_BIN) ./files/wifi-kzs.init $(1)/etc/init.d/wifi-kzs
endef

$(eval $(call BuildPackage,wifi-kzs))
EOF

cat > "$D/files/wifi-kzs.init" <<'EOF'
#!/bin/sh /etc/rc.common
START=99

start() {
	local i
	for i in $(seq 1 40); do
		[ -e /sys/class/net/wlan0 ] && [ -e /sys/class/net/wlan1 ] && break
		sleep 1
	done
	[ -e /sys/class/net/wlan0 ] || exit 0

	ip link set wlan0 up
	ip link set wlan1 up

	cat > /var/run/hostapd-kzs-5g.conf <<EOC
interface=wlan0
driver=nl80211
ssid=kzs-5g
hw_mode=a
channel=36
wpa=2
wpa_passphrase=12345678
wpa_key_mgmt=WPA-PSK
rsn_pairwise=CCMP
EOC

	cat > /var/run/hostapd-kzs.conf <<EOC
interface=wlan1
driver=nl80211
ssid=kzs
hw_mode=g
channel=6
wpa=2
wpa_passphrase=12345678
wpa_key_mgmt=WPA-PSK
rsn_pairwise=CCMP
EOC

	/usr/sbin/hostapd -B /var/run/hostapd-kzs-5g.conf
	/usr/sbin/hostapd -B /var/run/hostapd-kzs.conf

	for br in switch.1 br-lan; do
		if [ -e /sys/class/net/$br ]; then
			ip link set wlan0 master $br 2>/dev/null
			ip link set wlan1 master $br 2>/dev/null
			break
		fi
	done
}

stop() {
	killall hostapd 2>/dev/null
	ip link set wlan0 down 2>/dev/null
	ip link set wlan1 down 2>/dev/null
}
EOF
chmod +x "$D/files/wifi-kzs.init"

grep -q '^CONFIG_PACKAGE_wifi-kzs=y' /root/openwrt/.config || echo 'CONFIG_PACKAGE_wifi-kzs=y' >> /root/openwrt/.config
tail -3 /root/openwrt/.config
ls -l "$D" "$D/files"
