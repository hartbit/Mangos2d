# Builds the SDL XCFrameworks for iOS and macOS from the submodules in Dependencies/, and copies them
# to Libraries/Frameworks, where Package.swift expects them.

FRAMEWORKS_DIR = Libraries/Frameworks

SDL_XCODE_DIR = Dependencies/SDL/Xcode/SDL
SDL_IMAGE_XCODE_DIR = Dependencies/SDL_image/Xcode
SDL_TTF_XCODE_DIR = Dependencies/SDL_ttf/Xcode
SDL_MIXER_XCODE_DIR = Dependencies/SDL_mixer/Xcode

# Deployment target overrides, exported so nested xcodebuild invocations inherit them
XCODEBUILD = XCODE_XCCONFIG_FILE="$(CURDIR)/DeploymentTargets.xcconfig" xcodebuild

# $(call build_xcframework,<framework>,<Xcode directory>,<project>)
# Xcode builds into a folder of the submodule. The result is copied from there.
define build_xcframework
	@echo "Building $1.xcframework..."
	@if [ ! -d "$2/$3.xcodeproj" ]; then \
		echo "Error: Xcode project not found at $2/$3.xcodeproj"; \
		echo "Make sure the submodules are initialized: git submodule update --init --recursive"; \
		exit 1; \
	fi
	@$(XCODEBUILD) -project "$2/$3.xcodeproj" -scheme "$1.xcframework" -configuration Release -quiet
	@if [ ! -d "$2/build/$1.xcframework" ]; then \
		echo "Error: $1.xcframework not found in $2/build"; \
		exit 1; \
	fi
	@mkdir -p "$(FRAMEWORKS_DIR)"
	@rm -rf "$(FRAMEWORKS_DIR)/$1.xcframework"
	@cp -R "$2/build/$1.xcframework" "$(FRAMEWORKS_DIR)/$1.xcframework"
	@echo "✓ $1.xcframework ready at $(FRAMEWORKS_DIR)/$1.xcframework"
endef

.PHONY: ios-sdl
ios-sdl:
	$(call build_xcframework,SDL3,$(SDL_XCODE_DIR),SDL)
	$(call build_xcframework,SDL3_image,$(SDL_IMAGE_XCODE_DIR),SDL_image)
	$(call build_xcframework,SDL3_ttf,$(SDL_TTF_XCODE_DIR),SDL_ttf)
	$(call build_xcframework,SDL3_mixer,$(SDL_MIXER_XCODE_DIR),SDL_mixer)

.PHONY: ios-clean
ios-clean:
	rm -rf "$(FRAMEWORKS_DIR)"
	rm -rf "$(SDL_XCODE_DIR)/build/SDL3.xcframework"
	rm -rf "$(SDL_IMAGE_XCODE_DIR)/build/SDL3_image.xcframework"
	rm -rf "$(SDL_TTF_XCODE_DIR)/build/SDL3_ttf.xcframework"
	rm -rf "$(SDL_MIXER_XCODE_DIR)/build/SDL3_mixer.xcframework"
