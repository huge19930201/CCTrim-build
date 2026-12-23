# CCTrim - Control Center customization tweak (RootHide, arm64e)
THEOS_PACKAGE_SCHEME = roothide
TARGET = iphone:clang:16.5:16.0
ARCHS = arm64e

include $(THEOS)/makefiles/common.mk

TWEAK_NAME = CCTrim
CCTrim_FILES = Tweak.xm CCTrimConnectivityHooks.x CCTrimConnectivityBackgroundHooks.x CCTrimSettings.m CCTrimUtils.m CCTrimDiag.m HorizontalSliders.m \
               Vendor/BetterCCBrightness/BetterCCBHooks.x \
               $(wildcard Vendor/Masonry/Masonry/*.m)
CCTrim_FRAMEWORKS = UIKit Foundation CoreGraphics QuartzCore AudioToolbox MediaAccessibility
CCTrim_PRIVATE_FRAMEWORKS = ControlCenterUIKit MediaRemote BackBoardServices SpringBoardUIServices CoreBrightness ManagedConfiguration
CCTrim_LIBRARIES = Accessibility
CCTrim_CFLAGS = -fobjc-arc -O2 -Wno-deprecated-declarations -Wno-unused-parameter \
                -Wno-missing-noescape -Wno-objc-dictionary-duplicate-keys \
                -IVendor/BetterCCBrightness/include -IVendor/BetterCCBrightness \
                -IVendor/Masonry -IVendor/Masonry/Masonry
CCTrim_LDFLAGS = -Wl,-rpath,@loader_path/.jbroot/usr/lib

include $(THEOS_MAKE_PATH)/tweak.mk

SUBPROJECTS += CCTrimPrefs
include $(THEOS_MAKE_PATH)/aggregate.mk

after-install::
	install.exec "killall -9 SpringBoard || true"
