include $(TOPDIR)/rules.mk

PKG_NAME:=tachyon
PKG_VERSION:=2.0.0
PKG_RELEASE:=1
TACHYON_CORE_VERSION:=0.7.0

include $(INCLUDE_DIR)/package.mk

define Download/tachyon
  URL:=https://github.com/Dushnilin/tachyon/releases/download/v$(PKG_VERSION)
  FILE:=tachyon-aarch64-v$(PKG_VERSION).ipk
  HASH:=c4805eef7cf28784623be3560993d5552656ac1fe3ba7b38bc81223760fd010a
endef

define Download/tachyon-core
  URL:=https://github.com/Dushnilin/tachyon-core/releases/download/v$(TACHYON_CORE_VERSION)
  FILE:=tachyon-core-aarch64-v$(TACHYON_CORE_VERSION).ipk
  HASH:=96edc96b41c0d513e122c3e449a1f51c480fa80cae6b4346b0c61d8b599f3d1d
endef

$(eval $(call Download,tachyon))
$(eval $(call Download,tachyon-core))

define Package/tachyon-core
  SECTION:=net
  CATEGORY:=Network
  TITLE:=Tachyon routing engine
  URL:=https://github.com/Dushnilin/tachyon-core
  VERSION:=$(TACHYON_CORE_VERSION)-r$(PKG_RELEASE)
  DEPENDS:=@aarch64 +ca-bundle +kmod-inet-diag +kmod-tun
endef

define Package/tachyon
  SECTION:=net
  CATEGORY:=Network
  TITLE:=Tachyon routing manager and web interface
  URL:=https://github.com/Dushnilin/tachyon
  DEPENDS:=@aarch64 +tachyon-core +curl +firewall4 +ip-full +kmod-nft-tproxy +luci-base
endef

define Build/Prepare
	mkdir -p $(PKG_BUILD_DIR)/tachyon $(PKG_BUILD_DIR)/tachyon-core
	tar -xOzf $(DL_DIR)/tachyon-aarch64-v$(PKG_VERSION).ipk ./data.tar.gz > $(PKG_BUILD_DIR)/tachyon.tar.gz
	tar -xOzf $(DL_DIR)/tachyon-core-aarch64-v$(TACHYON_CORE_VERSION).ipk ./data.tar.gz > $(PKG_BUILD_DIR)/tachyon-core.tar.gz
	tar -xzf $(PKG_BUILD_DIR)/tachyon.tar.gz -C $(PKG_BUILD_DIR)/tachyon
	tar -xzf $(PKG_BUILD_DIR)/tachyon-core.tar.gz -C $(PKG_BUILD_DIR)/tachyon-core
endef

define Build/Compile
endef

define Package/tachyon-core/conffiles
/etc/config/tachyon-core
/etc/tachyon-core/config.json
endef

define Package/tachyon-core/install
	$(CP) $(PKG_BUILD_DIR)/tachyon-core/. $(1)/
	# The Tachyon daemon starts the core as needed.
	printf '\nboot() { return 0; }\n' >> $(1)/etc/init.d/tachyon-core
endef

define Package/tachyon/install
	$(CP) $(PKG_BUILD_DIR)/tachyon/. $(1)/
	# Preserve settings on sysupgrade, while taking the engine from the new image.
	printf '%s\n' /etc/tachyon/ /etc/tachyon-core/ > $(1)/lib/upgrade/keep.d/tachyon
endef

$(eval $(call BuildPackage,tachyon-core))
$(eval $(call BuildPackage,tachyon))
