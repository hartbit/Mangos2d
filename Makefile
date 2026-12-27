# Makefile for building SDL3 XCFrameworks
# This builds the SDL3.xcframework from the Xcode project and copies it to a location that can be committed to git

# Paths
SDL_XCODE_PROJECT = Dependencies/SDL/Xcode/SDL/SDL.xcodeproj
SDL_IMAGE_XCODE_PROJECT = Dependencies/SDL_image/Xcode/SDL_image.xcodeproj
SDL_TTF_XCODE_PROJECT = Dependencies/SDL_ttf/Xcode/SDL_ttf.xcodeproj
SDL_MIXER_XCODE_PROJECT = Dependencies/SDL_mixer/Xcode/SDL_mixer.xcodeproj
LIBRARIES_DIR = Libraries
FRAMEWORKS_DIR = $(LIBRARIES_DIR)/Frameworks

# XCFramework output paths (gitignored in SDL submodule)
SDL_XCFRAMEWORK_BUILD = Dependencies/SDL/Xcode/SDL/build/SDL3.xcframework
SDL_IMAGE_XCFRAMEWORK_BUILD = Dependencies/SDL_image/Xcode/build/SDL3_image.xcframework
SDL_TTF_XCFRAMEWORK_BUILD = Dependencies/SDL_ttf/Xcode/build/SDL3_ttf.xcframework
SDL_MIXER_XCFRAMEWORK_BUILD = Dependencies/SDL_mixer/Xcode/build/SDL3_mixer.xcframework

# Final paths (can be committed to git)
SDL_XCFRAMEWORK_FINAL = $(FRAMEWORKS_DIR)/SDL3.xcframework
SDL_IMAGE_XCFRAMEWORK_FINAL = $(FRAMEWORKS_DIR)/SDL3_image.xcframework
SDL_TTF_XCFRAMEWORK_FINAL = $(FRAMEWORKS_DIR)/SDL3_ttf.xcframework
SDL_MIXER_XCFRAMEWORK_FINAL = $(FRAMEWORKS_DIR)/SDL3_mixer.xcframework

# Build configurations
IOS_SDK = iphoneos
IOS_SIM_SDK = iphonesimulator
MACOS_SDK = macosx

# Deployment target overrides, exported so nested xcodebuild invocations inherit them
XCODEBUILD = XCODE_XCCONFIG_FILE="$(CURDIR)/DeploymentTargets.xcconfig" xcodebuild

# Default target
all: frameworks

# Create libraries directories
$(LIBRARIES_DIR):
	@mkdir -p $(LIBRARIES_DIR)

$(FRAMEWORKS_DIR): $(LIBRARIES_DIR)
	@mkdir -p $(FRAMEWORKS_DIR)

# Build SDL3.xcframework
sdl-framework: $(FRAMEWORKS_DIR)
	@echo "Building SDL3.xcframework..."
	@if [ ! -d "$(SDL_XCODE_PROJECT)" ]; then \
		echo "Error: SDL Xcode project not found at $(SDL_XCODE_PROJECT)"; \
		echo "Make sure SDL submodule is initialized: git submodule update --init --recursive"; \
		exit 1; \
	fi
	@$(XCODEBUILD) -project "$(SDL_XCODE_PROJECT)" -scheme "SDL3.xcframework" -configuration Release -quiet
	@if [ -d "$(SDL_XCFRAMEWORK_BUILD)" ]; then \
		echo "Copying SDL3.xcframework to $(SDL_XCFRAMEWORK_FINAL)..."; \
		rm -rf "$(SDL_XCFRAMEWORK_FINAL)"; \
		cp -R "$(SDL_XCFRAMEWORK_BUILD)" "$(SDL_XCFRAMEWORK_FINAL)"; \
		Scripts/slim-xcframework.sh "$(SDL_XCFRAMEWORK_FINAL)" || exit 1; \
		echo "✓ SDL3.xcframework ready at $(SDL_XCFRAMEWORK_FINAL)"; \
	else \
		echo "Error: SDL3.xcframework build failed or not found at $(SDL_XCFRAMEWORK_BUILD)"; \
		exit 1; \
	fi

# Build SDL3_image.xcframework
sdl-image-framework: $(FRAMEWORKS_DIR)
	@echo "Building SDL3_image.xcframework..."
	@if [ ! -d "$(SDL_IMAGE_XCODE_PROJECT)" ]; then \
		echo "Error: SDL_image Xcode project not found at $(SDL_IMAGE_XCODE_PROJECT)"; \
		echo "Make sure SDL_image submodule is initialized: git submodule update --init --recursive"; \
		exit 1; \
	fi
	@$(XCODEBUILD) -project "$(SDL_IMAGE_XCODE_PROJECT)" -scheme "SDL3_image.xcframework" -configuration Release -quiet
	@if [ -d "$(SDL_IMAGE_XCFRAMEWORK_BUILD)" ]; then \
		echo "Copying SDL3_image.xcframework to $(SDL_IMAGE_XCFRAMEWORK_FINAL)..."; \
		rm -rf "$(SDL_IMAGE_XCFRAMEWORK_FINAL)"; \
		cp -R "$(SDL_IMAGE_XCFRAMEWORK_BUILD)" "$(SDL_IMAGE_XCFRAMEWORK_FINAL)"; \
		Scripts/slim-xcframework.sh "$(SDL_IMAGE_XCFRAMEWORK_FINAL)" || exit 1; \
		echo "✓ SDL3_image.xcframework ready at $(SDL_IMAGE_XCFRAMEWORK_FINAL)"; \
	else \
		echo "Error: SDL3_image.xcframework build failed or not found at $(SDL_IMAGE_XCFRAMEWORK_BUILD)"; \
		exit 1; \
	fi

# Build SDL3_ttf.xcframework
sdl-ttf-framework: $(FRAMEWORKS_DIR)
	@echo "Building SDL3_ttf.xcframework..."
	@if [ ! -d "$(SDL_TTF_XCODE_PROJECT)" ]; then \
		echo "Error: SDL_ttf Xcode project not found at $(SDL_TTF_XCODE_PROJECT)"; \
		echo "Make sure SDL_ttf submodule is initialized: git submodule update --init --recursive"; \
		exit 1; \
	fi
	@$(XCODEBUILD) -project "$(SDL_TTF_XCODE_PROJECT)" -scheme "SDL3_ttf.xcframework" -configuration Release -quiet
	@if [ -d "$(SDL_TTF_XCFRAMEWORK_BUILD)" ]; then \
		echo "Copying SDL3_ttf.xcframework to $(SDL_TTF_XCFRAMEWORK_FINAL)..."; \
		rm -rf "$(SDL_TTF_XCFRAMEWORK_FINAL)"; \
		cp -R "$(SDL_TTF_XCFRAMEWORK_BUILD)" "$(SDL_TTF_XCFRAMEWORK_FINAL)"; \
		Scripts/slim-xcframework.sh "$(SDL_TTF_XCFRAMEWORK_FINAL)" || exit 1; \
		echo "✓ SDL3_ttf.xcframework ready at $(SDL_TTF_XCFRAMEWORK_FINAL)"; \
	else \
		echo "Error: SDL3_ttf.xcframework build failed or not found at $(SDL_TTF_XCFRAMEWORK_BUILD)"; \
		exit 1; \
	fi

# Build SDL3_mixer.xcframework
sdl-mixer-framework: $(FRAMEWORKS_DIR)
	@echo "Building SDL3_mixer.xcframework..."
	@if [ ! -d "$(SDL_MIXER_XCODE_PROJECT)" ]; then \
		echo "Error: SDL_mixer Xcode project not found at $(SDL_MIXER_XCODE_PROJECT)"; \
		echo "Make sure SDL_mixer submodule is initialized: git submodule update --init --recursive"; \
		exit 1; \
	fi
	@$(XCODEBUILD) -project "$(SDL_MIXER_XCODE_PROJECT)" -scheme "SDL3_mixer.xcframework" -configuration Release -quiet
	@if [ -d "$(SDL_MIXER_XCFRAMEWORK_BUILD)" ]; then \
		echo "Copying SDL3_mixer.xcframework to $(SDL_MIXER_XCFRAMEWORK_FINAL)..."; \
		rm -rf "$(SDL_MIXER_XCFRAMEWORK_FINAL)"; \
		cp -R "$(SDL_MIXER_XCFRAMEWORK_BUILD)" "$(SDL_MIXER_XCFRAMEWORK_FINAL)"; \
		Scripts/slim-xcframework.sh "$(SDL_MIXER_XCFRAMEWORK_FINAL)" || exit 1; \
		echo "✓ SDL3_mixer.xcframework ready at $(SDL_MIXER_XCFRAMEWORK_FINAL)"; \
	else \
		echo "Error: SDL3_mixer.xcframework build failed or not found at $(SDL_MIXER_XCFRAMEWORK_BUILD)"; \
		exit 1; \
	fi

# Build all frameworks
frameworks: sdl-framework sdl-image-framework sdl-ttf-framework sdl-mixer-framework

# Clean build artifacts
clean:
	@echo "Cleaning build artifacts..."
	@rm -rf $(LIBRARIES_DIR)
	@if [ -d "$(SDL_XCFRAMEWORK_BUILD)" ]; then rm -rf "$(SDL_XCFRAMEWORK_BUILD)"; fi
	@if [ -d "$(SDL_IMAGE_XCFRAMEWORK_BUILD)" ]; then rm -rf "$(SDL_IMAGE_XCFRAMEWORK_BUILD)"; fi
	@if [ -d "$(SDL_TTF_XCFRAMEWORK_BUILD)" ]; then rm -rf "$(SDL_TTF_XCFRAMEWORK_BUILD)"; fi
	@if [ -d "$(SDL_MIXER_XCFRAMEWORK_BUILD)" ]; then rm -rf "$(SDL_MIXER_XCFRAMEWORK_BUILD)"; fi
	@echo "✓ Cleaned"

# Clean and rebuild everything
rebuild: clean frameworks

# Check if frameworks exist
check:
	@echo "Checking framework status..."
	@if [ -d "$(SDL_XCFRAMEWORK_FINAL)" ]; then \
		echo "✓ SDL3.xcframework exists at $(SDL_XCFRAMEWORK_FINAL)"; \
	else \
		echo "✗ SDL3.xcframework missing at $(SDL_XCFRAMEWORK_FINAL)"; \
	fi
	@if [ -d "$(SDL_IMAGE_XCFRAMEWORK_FINAL)" ]; then \
		echo "✓ SDL3_image.xcframework exists at $(SDL_IMAGE_XCFRAMEWORK_FINAL)"; \
	else \
		echo "✗ SDL3_image.xcframework missing at $(SDL_IMAGE_XCFRAMEWORK_FINAL)"; \
	fi
	@if [ -d "$(SDL_TTF_XCFRAMEWORK_FINAL)" ]; then \
		echo "✓ SDL3_ttf.xcframework exists at $(SDL_TTF_XCFRAMEWORK_FINAL)"; \
	else \
		echo "✗ SDL3_ttf.xcframework missing at $(SDL_TTF_XCFRAMEWORK_FINAL)"; \
	fi
	@if [ -d "$(SDL_MIXER_XCFRAMEWORK_FINAL)" ]; then \
		echo "✓ SDL3_mixer.xcframework exists at $(SDL_MIXER_XCFRAMEWORK_FINAL)"; \
	else \
		echo "✗ SDL3_mixer.xcframework missing at $(SDL_MIXER_XCFRAMEWORK_FINAL)"; \
	fi

# Initialize submodules
submodules:
	@echo "Initializing and updating submodules..."
	@git submodule update --init --recursive
	@echo "✓ Submodules initialized"

# Setup everything from scratch
setup: submodules frameworks
	@echo "✓ Setup complete! You can now add the frameworks to git:"
	@echo "  git add $(FRAMEWORKS_DIR)"

# Help
help:
	@echo "Available targets:"
	@echo "  all              - Build all frameworks (default)"
	@echo "  frameworks       - Build SDL3, SDL3_image, SDL3_ttf, and SDL3_mixer frameworks"
	@echo "  sdl-framework    - Build only SDL3.xcframework"
	@echo "  sdl-image-framework - Build only SDL3_image.xcframework"
	@echo "  sdl-ttf-framework - Build only SDL3_ttf.xcframework"
	@echo "  sdl-mixer-framework - Build only SDL3_mixer.xcframework"
	@echo "  check            - Check if frameworks exist"
	@echo "  clean            - Clean build artifacts"
	@echo "  rebuild          - Clean and rebuild everything"
	@echo "  submodules       - Initialize and update git submodules"
	@echo "  setup            - Full setup from scratch (submodules + frameworks)"
	@echo "  help             - Show this help message"
	@echo ""
	@echo "After running 'make frameworks', you can add the frameworks to git:"
	@echo "  git add $(FRAMEWORKS_DIR)"

.PHONY: all frameworks sdl-framework sdl-image-framework sdl-ttf-framework sdl-mixer-framework clean rebuild check submodules setup help
