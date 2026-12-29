# Makefile for building the SDL libraries. See Docs/SDL_LIBRARIES.md.

# Lists the targets to run by hand. The others are steps of these, or run by the release workflow.
.PHONY: help
help:
	@echo "Available targets:"
	@echo "  sdl          - Build the SDL libraries for all platforms"
	@echo "  clean        - Remove the SDL libraries for all platforms"
	@echo "  sdl-headers  - Copy the SDL headers to Sources, after updating SDL"
	@echo "  help         - Show this help message (default)"

include Make/Sources.mk
include Make/Headers.mk
include Make/Apple.mk
include Make/Android.mk
include Make/Package.mk

.PHONY: sdl
sdl: sdl-apple sdl-android

.PHONY: clean
clean:
	rm -rf "$(FRAMEWORKS_DIR)" "$(ANDROID_BUNDLE)" "$(SDL_PACKAGE_DIR)"
	rm -rf $(foreach lib,SDL SDL_image SDL_ttf SDL_mixer,"$(call android_build_dir,$(lib))")
	rm -rf "$(SDL_XCODE_DIR)/build/SDL3.xcframework"
	rm -rf "$(SDL_IMAGE_XCODE_DIR)/build/SDL3_image.xcframework"
	rm -rf "$(SDL_TTF_XCODE_DIR)/build/SDL3_ttf.xcframework"
	rm -rf "$(SDL_MIXER_XCODE_DIR)/build/SDL3_mixer.xcframework"
