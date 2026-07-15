include $(TOPDIR)/rules.mk

PKG_NAME:=rax3000m-custom
PKG_VERSION:=1.0.0
PKG_RELEASE:=1

PKG_LICENSE:=MIT
PKG_MAINTAINER:=fucknineteen

include $(INCLUDE_DIR)/package.mk

define Package/rax3000m-custom
  SECTION:=base
  CATEGORY:=Base system
  TITLE:=RAX3000M defaults and Android USB WAN helper
  DEPENDS:=+uci +ubus +kmod-usb-net-rndis +kmod-usb-net-cdc-ether +kmod-usb-net-cdc-ncm +usbutils
endef

define Package/rax3000m-custom/description
  RAX3000M Argon defaults, LAN address, QuickStart service activation
  and plug-and-play Android USB tethering assistant with auto, repair, watch.
endef

define Build/Compile
endef

define Package/rax3000m-custom/install
	$(INSTALL_DIR) $(1)/usr/bin
	$(INSTALL_BIN) ./files/usr/bin/usb-wan $(1)/usr/bin/usb-wan
	$(INSTALL_DIR) $(1)/etc/uci-defaults
	$(INSTALL_BIN) ./files/etc/uci-defaults/99-rax3000m-defaults \
		$(1)/etc/uci-defaults/99-rax3000m-defaults
	$(INSTALL_DIR) $(1)/etc/init.d
	$(INSTALL_BIN) ./files/etc/init.d/usbwan-auto \
		$(1)/etc/init.d/usbwan-auto
	$(INSTALL_DIR) $(1)/etc/hotplug.d/net
	$(INSTALL_BIN) ./files/etc/hotplug.d/net/98-usbwan-auto \
		$(1)/etc/hotplug.d/net/98-usbwan-auto
endef

$(eval $(call BuildPackage,rax3000m-custom))
