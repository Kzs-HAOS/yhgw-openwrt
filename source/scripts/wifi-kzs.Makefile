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

define Build/Prepare
	mkdir -p $(PKG_BUILD_DIR)
endef

define Build/Compile
endef

$(eval $(call BuildPackage,wifi-kzs))
