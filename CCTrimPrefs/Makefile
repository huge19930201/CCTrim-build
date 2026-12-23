THEOS_PACKAGE_SCHEME = roothide
TARGET = iphone:clang:16.5:16.0
ARCHS = arm64e

include $(THEOS)/makefiles/common.mk

BUNDLE_NAME = CCTrimPrefs
CCTrimPrefs_FILES = $(wildcard *.m)
CCTrimPrefs_INSTALL_PATH = /Library/PreferenceBundles
CCTrimPrefs_FRAMEWORKS = UIKit Foundation CoreGraphics QuartzCore PhotosUI UniformTypeIdentifiers
CCTrimPrefs_PRIVATE_FRAMEWORKS = Preferences
CCTrimPrefs_CFLAGS = -fobjc-arc -O2 -Wno-deprecated-declarations -Wno-unused-parameter

include $(THEOS_MAKE_PATH)/bundle.mk
