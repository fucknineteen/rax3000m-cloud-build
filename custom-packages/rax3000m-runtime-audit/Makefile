#
# Copyright (C) 2026 OpenWrt.org
#
# This is free software, licensed under the GNU General Public License v2.
# See /LICENSE for more information.
#

include $(TOPDIR)/rules.mk

PKG_NAME:=rax3000m-runtime-audit
PKG_VERSION:=1.0
PKG_RELEASE:=1

PKG_MAINTAINER:=RAX3000M Diagnostics
PKG_LICENSE:=GPL-2.0-only

include $(INCLUDE_DIR)/package.mk

define Package/rax3000m-runtime-audit
  SECTION:=utils
  CATEGORY:=Utilities
  TITLE:=RAX3000M runtime diagnostic audit tool
  DEPENDS:=+rpcd +uhttpd +luci-base +iwinfo +mtwifi-cfg
  PKGARCH:=all
endef

define Build/Prepare
endef

define Build/Configure
endef

define Build/Compile
endef

define Package/rax3000m-runtime-audit/install
	$(INSTALL_DIR) $(1)/usr/bin
	$(INSTALL_BIN) ./files/rax3000m-runtime-check $(1)/usr/bin/rax3000m-runtime-check
endef

$(eval $(call BuildPackage,rax3000m-runtime-audit))
