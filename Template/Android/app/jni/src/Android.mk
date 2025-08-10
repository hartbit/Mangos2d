LOCAL_PATH := $(call my-dir)
ROOT_PATH := $(LOCAL_PATH)/../../../..
SDL3_PATH  := $(ROOT_PATH)/Dependencies/SDL3
SDL3_IMAGE_PATH  := $(ROOT_PATH)/Dependencies/SDL3_image
SWIFTPM_BUILD_PATH := $(ROOT_PATH)/.build/aarch64-unknown-linux-android24/debug
SWIFTSDK_PATH := $(HOME)/.swiftpm/swift-sdks/swift-6.1.2-RELEASE-android-24-0.1.artifactbundle/swift-6.1.2-release-android-24-sdk/android-27c-sysroot/usr/lib/aarch64-linux-android

include $(CLEAR_VARS)
LOCAL_MODULE := SDL3
LOCAL_SRC_FILES := $(SDL3_PATH)/build/android/lib/$(TARGET_ARCH_ABI)/libSDL3.so
LOCAL_EXPORT_C_INCLUDES := $(SDL3_PATH)/include
include $(PREBUILT_SHARED_LIBRARY)

include $(CLEAR_VARS)
LOCAL_MODULE := SDL3_image
LOCAL_SRC_FILES := $(SDL3_IMAGE_PATH)/build/android/lib/$(TARGET_ARCH_ABI)/libSDL3_image.so
LOCAL_EXPORT_C_INCLUDES := $(SDL3_IMAGE_PATH)/include
include $(PREBUILT_SHARED_LIBRARY)

include $(CLEAR_VARS)
LOCAL_MODULE := swiftSwiftOnoneSupport
LOCAL_SRC_FILES := $(SWIFTSDK_PATH)/libswiftSwiftOnoneSupport.so
include $(PREBUILT_SHARED_LIBRARY)

include $(CLEAR_VARS)
LOCAL_MODULE := swiftCore
LOCAL_SRC_FILES := $(SWIFTSDK_PATH)/libswiftCore.so
include $(PREBUILT_SHARED_LIBRARY)

include $(CLEAR_VARS)
LOCAL_MODULE := swift_Concurrency
LOCAL_SRC_FILES := $(SWIFTSDK_PATH)/libswift_Concurrency.so
include $(PREBUILT_SHARED_LIBRARY)

include $(CLEAR_VARS)
LOCAL_MODULE := swift_StringProcessing
LOCAL_SRC_FILES := $(SWIFTSDK_PATH)/libswift_StringProcessing.so
include $(PREBUILT_SHARED_LIBRARY)

include $(CLEAR_VARS)
LOCAL_MODULE := swift_RegexParser
LOCAL_SRC_FILES := $(SWIFTSDK_PATH)/libswift_RegexParser.so
include $(PREBUILT_SHARED_LIBRARY)

include $(CLEAR_VARS)
LOCAL_MODULE := swift_Builtin_float
LOCAL_SRC_FILES := $(SWIFTSDK_PATH)/libswift_Builtin_float.so
include $(PREBUILT_SHARED_LIBRARY)

include $(CLEAR_VARS)
LOCAL_MODULE := swift_math
LOCAL_SRC_FILES := $(SWIFTSDK_PATH)/libswift_math.so
include $(PREBUILT_SHARED_LIBRARY)

include $(CLEAR_VARS)
LOCAL_MODULE := swiftAndroid
LOCAL_SRC_FILES := $(SWIFTSDK_PATH)/libswiftAndroid.so
include $(PREBUILT_SHARED_LIBRARY)

include $(CLEAR_VARS)
LOCAL_MODULE := BlocksRuntime
LOCAL_SRC_FILES := $(SWIFTSDK_PATH)/libBlocksRuntime.so
include $(PREBUILT_SHARED_LIBRARY)

include $(CLEAR_VARS)
LOCAL_MODULE := dispatch
LOCAL_SRC_FILES := $(SWIFTSDK_PATH)/libdispatch.so
include $(PREBUILT_SHARED_LIBRARY)

include $(CLEAR_VARS)
LOCAL_MODULE := swiftDispatch
LOCAL_SRC_FILES := $(SWIFTSDK_PATH)/libswiftDispatch.so
include $(PREBUILT_SHARED_LIBRARY)

include $(CLEAR_VARS)
LOCAL_MODULE := Foundation
LOCAL_SRC_FILES := $(SWIFTSDK_PATH)/libFoundation.so
include $(PREBUILT_SHARED_LIBRARY)

include $(CLEAR_VARS)
LOCAL_MODULE := FoundationEssentials
LOCAL_SRC_FILES := $(SWIFTSDK_PATH)/libFoundationEssentials.so
include $(PREBUILT_SHARED_LIBRARY)

include $(CLEAR_VARS)
LOCAL_MODULE := FoundationInternationalization
LOCAL_SRC_FILES := $(SWIFTSDK_PATH)/libFoundationInternationalization.so
include $(PREBUILT_SHARED_LIBRARY)

include $(CLEAR_VARS)
LOCAL_MODULE := c++_shared
LOCAL_SRC_FILES := $(SWIFTSDK_PATH)/libc++_shared.so
include $(PREBUILT_SHARED_LIBRARY)

include $(CLEAR_VARS)
LOCAL_MODULE := _FoundationICU
LOCAL_SRC_FILES := $(SWIFTSDK_PATH)/lib_FoundationICU.so
include $(PREBUILT_SHARED_LIBRARY)

include $(CLEAR_VARS)
LOCAL_MODULE := swiftSynchronization
LOCAL_SRC_FILES := $(SWIFTSDK_PATH)/libswiftSynchronization.so
include $(PREBUILT_SHARED_LIBRARY)

include $(CLEAR_VARS)
LOCAL_MODULE := android-spawn
LOCAL_SRC_FILES := $(SWIFTSDK_PATH)/libandroid-spawn.so
include $(PREBUILT_SHARED_LIBRARY)

include $(CLEAR_VARS)
LOCAL_MODULE := Mangos2d
LOCAL_SRC_FILES := $(SWIFTPM_BUILD_PATH)/libMangos2d.so
include $(PREBUILT_SHARED_LIBRARY)

include $(CLEAR_VARS)
LOCAL_MODULE := GraviMazeShared
LOCAL_SRC_FILES := $(SWIFTPM_BUILD_PATH)/libGraviMazeShared.so
include $(PREBUILT_SHARED_LIBRARY)

include $(CLEAR_VARS)
LOCAL_MODULE := main
LOCAL_SRC_FILES := main.c
LOCAL_C_INCLUDES := $(SDL3_PATH)/include
LOCAL_SHARED_LIBRARIES := SDL3 SDL3_image swiftSwiftOnoneSupport swiftCore swift_Concurrency swift_StringProcessing swift_RegexParser swift_Builtin_float swift_math swiftAndroid BlocksRuntime dispatch swiftDispatch Foundation FoundationEssentials FoundationInternationalization c++_shared _FoundationICU swiftSynchronization android-spawn Mangos2d GraviMazeShared
LOCAL_LDLIBS := -lGLESv1_CM -lGLESv2 -lOpenSLES -llog -landroid # SDL
include $(BUILD_SHARED_LIBRARY)
