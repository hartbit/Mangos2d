# Builds the SDL libraries for Android from the submodules in Dependencies/, as static libraries.
# They are packed into Libraries/SDLAndroid.artifactbundle, where Package.swift expects them, and
# end up inside libMangos2d.so.
#
# Games can run this from their own build:
#   make -C path/to/Mangos2d sdl-android ANDROID_NDK_HOME=path/to/ndk

ANDROID_ABI := arm64-v8a
ANDROID_PLATFORM := android-24
ANDROID_TRIPLE := aarch64-unknown-linux-android

# ANDROID_NDK_HOME comes from the environment, or from the command line as above.
ANDROID_TOOLCHAIN_FILE = $(ANDROID_NDK_HOME)/build/cmake/android.toolchain.cmake
ANDROID_NDK_BIN = $(wildcard $(ANDROID_NDK_HOME)/toolchains/llvm/prebuilt/*/bin)

# Parallel compile jobs per library.
JOBS ?= $(shell getconf _NPROCESSORS_ONLN)

SDL_DEPS_DIR := $(CURDIR)/Dependencies
ANDROID_BUNDLE := Libraries/SDLAndroid.artifactbundle

# $(call android_build_dir,<submodule>)
android_build_dir = $(SDL_DEPS_DIR)/$1/build/android

SDL_ANDROID_INSTALL_DIR := $(call android_build_dir,SDL)/install

SDL_ANDROID_LIB := $(call android_build_dir,SDL)/libSDL3.a
SDL_IMAGE_ANDROID_LIB := $(call android_build_dir,SDL_image)/libSDL3_image.a
SDL_TTF_ANDROID_LIB := $(call android_build_dir,SDL_ttf)/libSDL3_ttf.a
SDL_MIXER_ANDROID_LIB := $(call android_build_dir,SDL_mixer)/libSDL3_mixer.a
SDL_ANDROID_LIBS := $(SDL_ANDROID_LIB) $(SDL_IMAGE_ANDROID_LIB) $(SDL_TTF_ANDROID_LIB) $(SDL_MIXER_ANDROID_LIB)

# The NDK always adds debug symbols. These flags keep local paths such as /Users/<name> out of them.
ANDROID_PREFIX_MAP = -ffile-prefix-map=$(CURDIR)/= -ffile-prefix-map=$(ANDROID_NDK_HOME)=ndk

# CMAKE_POSITION_INDEPENDENT_CODE lets the static libraries be linked into a .so.
#
# CMAKE_POLICY_VERSION_MINIMUM=3.5 lets CMake 4.x configure SDL_ttf's bundled
# freetype, whose CMakeLists still declares cmake_minimum_required(VERSION 3.0).
ANDROID_CMAKE_FLAGS = \
	-DCMAKE_TOOLCHAIN_FILE="$(ANDROID_TOOLCHAIN_FILE)" \
	-DANDROID_ABI=$(ANDROID_ABI) \
	-DANDROID_PLATFORM=$(ANDROID_PLATFORM) \
	-DCMAKE_BUILD_TYPE=Release \
	-DBUILD_SHARED_LIBS=OFF \
	-DCMAKE_POSITION_INDEPENDENT_CODE=ON \
	-DCMAKE_C_FLAGS="$(ANDROID_PREFIX_MAP)" \
	-DCMAKE_CXX_FLAGS="$(ANDROID_PREFIX_MAP)" \
	-DCMAKE_ASM_FLAGS="$(ANDROID_PREFIX_MAP)" \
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
	cmake -S "$(SDL_DEPS_DIR)/$1" -B "$(call android_build_dir,$1)" $(ANDROID_CMAKE_FLAGS) $2
	cmake --build "$(call android_build_dir,$1)" -j$(JOBS)
endef

SDL3_DIR_FLAG = -DSDL3_DIR="$(SDL_ANDROID_INSTALL_DIR)/lib/cmake/SDL3"

.PHONY: sdl-android
sdl-android: $(ANDROID_BUNDLE)/info.json

# Each library is rebuilt when this file changes, or when its version header does (which
# happens when a submodule is updated to another release).
$(SDL_ANDROID_LIBS): Make/Android.mk

$(SDL_ANDROID_LIB): $(SDL_DEPS_DIR)/SDL/include/SDL3/SDL_version.h
	$(call build_android_library,SDL,-DSDL_TESTS=OFF -DSDL_SHARED=OFF -DSDL_STATIC=ON)
	cmake --install "$(call android_build_dir,SDL)" --prefix "$(SDL_ANDROID_INSTALL_DIR)"

# zlib's CMakeLists renames a file in its own sources, so put it back to keep the submodule clean.
ZLIB_DIR := $(SDL_DEPS_DIR)/SDL_image/external/zlib

$(SDL_IMAGE_ANDROID_LIB): $(SDL_DEPS_DIR)/SDL_image/include/SDL3_image/SDL_image.h $(SDL_ANDROID_LIB)
	$(call build_android_library,SDL_image,$(SDL3_DIR_FLAG) -DSDLIMAGE_SAMPLES=OFF)
	@if [ -f "$(ZLIB_DIR)/zconf.h.included" ]; then mv "$(ZLIB_DIR)/zconf.h.included" "$(ZLIB_DIR)/zconf.h"; fi

# Unlike SDL_ttf, SDL_image doesn't put these libraries that it bundles into its own archive.
SDL_IMAGE_ANDROID_VENDORED_LIBS = $(foreach lib,\
	zlib-build/libz.a libwebp-build/libcpufeatures-webp.a libwebp-build/libsharpyuv.a,\
	"$(call android_build_dir,SDL_image)/external/$(lib)")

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

# $(call pack_android_library,<name>,<archives>)
# Packs a library as a single object file. SDL's Java code finds its native functions by name when
# the game runs, so nothing refers to them at link time and the linker would leave their files out.
define pack_android_library
	"$(ANDROID_NDK_BIN)/ld.lld" -r --whole-archive $2 -o "$(ANDROID_BUNDLE)/$1.o"
	"$(ANDROID_NDK_BIN)/llvm-ar" rcsD "$(ANDROID_BUNDLE)/lib$1.a" "$(ANDROID_BUNDLE)/$1.o"
	rm "$(ANDROID_BUNDLE)/$1.o"
endef

# $(call android_artifact,<name>,<version>)
android_artifact = "$1": { "type": "staticLibrary", "version": "$2", "variants": [ \
	{ "path": "lib$1.a", "supportedTriples": ["$(ANDROID_TRIPLE)"], \
	"staticLibraryMetadata": { "headerPaths": [] } } ] }

# The headers aren't in the bundle: SwiftPM doesn't pass their location on to packages that depend
# on Mangos2d. They're in Sources/SDL*/include instead (see Make/Headers.mk).
$(ANDROID_BUNDLE)/info.json: $(SDL_ANDROID_LIBS)
	rm -rf "$(ANDROID_BUNDLE)"
	mkdir -p "$(ANDROID_BUNDLE)"
	$(call pack_android_library,SDL3,"$(SDL_ANDROID_LIB)")
	$(call pack_android_library,SDL3_image,"$(SDL_IMAGE_ANDROID_LIB)" $(SDL_IMAGE_ANDROID_VENDORED_LIBS))
	$(call pack_android_library,SDL3_ttf,"$(SDL_TTF_ANDROID_LIB)")
	$(call pack_android_library,SDL3_mixer,"$(SDL_MIXER_ANDROID_LIB)")
	@echo '{ "schemaVersion": "1.0", "artifacts": {' \
		'$(call android_artifact,SDL3,$(SDL_VERSION)),' \
		'$(call android_artifact,SDL3_image,$(SDL_IMAGE_VERSION)),' \
		'$(call android_artifact,SDL3_ttf,$(SDL_TTF_VERSION)),' \
		'$(call android_artifact,SDL3_mixer,$(SDL_MIXER_VERSION))' \
		'} }' > "$@"

# A library whose recipe failed halfway must not look up to date.
.DELETE_ON_ERROR:
