# Builds the SDL libraries for Android from the submodules in Dependencies/.
# Package.swift links against the results, in Dependencies/<library>/build/android/lib/<ABI>.
#
# Games can run this from their own build:
#   make -C path/to/Mangos2d android-sdl ANDROID_NDK_HOME=path/to/ndk

ANDROID_ABI := arm64-v8a
ANDROID_PLATFORM := android-28

# ANDROID_NDK_HOME comes from the environment, or from the command line as above.
ANDROID_TOOLCHAIN_FILE = $(ANDROID_NDK_HOME)/build/cmake/android.toolchain.cmake

# Parallel compile jobs per library.
JOBS ?= $(shell getconf _NPROCESSORS_ONLN)

SDL_DEPS_DIR := $(CURDIR)/Dependencies

# $(call android_build_dir,<submodule>)
android_build_dir = $(SDL_DEPS_DIR)/$1/build/android
# $(call android_lib_dir,<submodule>)
android_lib_dir = $(call android_build_dir,$1)/lib/$(ANDROID_ABI)

SDL_ANDROID_INSTALL_DIR := $(call android_build_dir,SDL)/install

SDL_ANDROID_LIB := $(call android_lib_dir,SDL)/libSDL3.so
SDL_IMAGE_ANDROID_LIB := $(call android_lib_dir,SDL_image)/libSDL3_image.so
SDL_TTF_ANDROID_LIB := $(call android_lib_dir,SDL_ttf)/libSDL3_ttf.so
SDL_MIXER_ANDROID_LIB := $(call android_lib_dir,SDL_mixer)/libSDL3_mixer.so
SDL_ANDROID_LIBS := $(SDL_ANDROID_LIB) $(SDL_IMAGE_ANDROID_LIB) $(SDL_TTF_ANDROID_LIB) $(SDL_MIXER_ANDROID_LIB)

# ANDROID_SUPPORT_FLEXIBLE_PAGE_SIZES=ON makes the NDK r27 linker emit
# 16 KB-aligned LOAD segments (-Wl,-z,max-page-size=16384). Required so the SDL
# .so files load on Android 15+ devices that use 16 KB memory pages; r27 defaults
# this OFF (4 KB), which made dlopen fail at startup with
# "empty/missing DT_HASH/DT_GNU_HASH". A game's own native code needs the same setting.
#
# CMAKE_POLICY_VERSION_MINIMUM=3.5 lets CMake 4.x configure SDL_ttf's bundled
# freetype, whose CMakeLists still declares cmake_minimum_required(VERSION 3.0).
ANDROID_CMAKE_FLAGS = \
	-DCMAKE_TOOLCHAIN_FILE="$(ANDROID_TOOLCHAIN_FILE)" \
	-DANDROID_ABI=$(ANDROID_ABI) \
	-DANDROID_PLATFORM=$(ANDROID_PLATFORM) \
	-DANDROID_SUPPORT_FLEXIBLE_PAGE_SIZES=ON \
	-DBUILD_SHARED_LIBS=ON \
	-DCMAKE_POLICY_VERSION_MINIMUM=3.5

# $(call build_android_library,<submodule>,<extra cmake flags>)
# Starts from an empty build directory, as CMake would otherwise keep cached options
# and libraries from an earlier version or configuration.
define build_android_library
	@if [ ! -f "$(ANDROID_TOOLCHAIN_FILE)" ]; then \
		echo "Error: Android NDK not found (ANDROID_NDK_HOME=$(ANDROID_NDK_HOME))"; \
		echo "Set ANDROID_NDK_HOME to the NDK used with the Swift SDK for Android"; \
		exit 1; \
	fi
	rm -rf "$(call android_build_dir,$1)"
	cmake -S "$(SDL_DEPS_DIR)/$1" -B "$(call android_build_dir,$1)" $(ANDROID_CMAKE_FLAGS) \
		-DCMAKE_LIBRARY_OUTPUT_DIRECTORY="$(call android_lib_dir,$1)" $2
	cmake --build "$(call android_build_dir,$1)" -j$(JOBS)
endef

SDL3_DIR_FLAG = -DSDL3_DIR="$(SDL_ANDROID_INSTALL_DIR)/lib/cmake/SDL3"

.PHONY: android-sdl
android-sdl: $(SDL_ANDROID_LIBS)

# Each library is rebuilt when this file changes, or when its version header does (which
# happens when a submodule is updated to another release).
$(SDL_ANDROID_LIBS): Make/Android.mk

$(SDL_ANDROID_LIB): $(SDL_DEPS_DIR)/SDL/include/SDL3/SDL_version.h
	$(call build_android_library,SDL,-DSDL_TESTS=OFF)
	cmake --install "$(call android_build_dir,SDL)" --prefix "$(SDL_ANDROID_INSTALL_DIR)"

# zlib's CMakeLists renames a file in its own sources, so put it back to keep the submodule clean.
ZLIB_DIR := $(SDL_DEPS_DIR)/SDL_image/external/zlib

$(SDL_IMAGE_ANDROID_LIB): $(SDL_DEPS_DIR)/SDL_image/include/SDL3_image/SDL_image.h $(SDL_ANDROID_LIB)
	$(call build_android_library,SDL_image,$(SDL3_DIR_FLAG) -DSDLIMAGE_SAMPLES=OFF)
	@if [ -f "$(ZLIB_DIR)/zconf.h.included" ]; then mv "$(ZLIB_DIR)/zconf.h.included" "$(ZLIB_DIR)/zconf.h"; fi

$(SDL_TTF_ANDROID_LIB): $(SDL_DEPS_DIR)/SDL_ttf/include/SDL3_ttf/SDL_ttf.h $(SDL_ANDROID_LIB)
	$(call build_android_library,SDL_ttf,$(SDL3_DIR_FLAG) -DSDLTTF_SAMPLES=OFF)

# mpg123 and libgme are LGPL, and TiMidity (MIDI) is under the Artistic License. None is needed:
# dr_mp3 decodes MP3, and the Apple frameworks don't include them either.
$(SDL_MIXER_ANDROID_LIB): $(SDL_DEPS_DIR)/SDL_mixer/include/SDL3_mixer/SDL_mixer.h $(SDL_ANDROID_LIB)
	$(call build_android_library,SDL_mixer,$(SDL3_DIR_FLAG) \
		-DSDLMIXER_MP3_MPG123=OFF \
		-DSDLMIXER_GME=OFF \
		-DSDLMIXER_MIDI=OFF \
		-DSDLMIXER_TESTS=OFF \
		-DSDLMIXER_EXAMPLES=OFF)

.PHONY: android-clean
android-clean:
	rm -rf $(foreach lib,SDL SDL_image SDL_ttf SDL_mixer,"$(call android_build_dir,$(lib))")

# A library whose recipe failed halfway must not look up to date.
.DELETE_ON_ERROR:
