# Zips the SDL libraries for a GitHub release, as SwiftPM's binary targets expect them. The release
# workflow (.github/workflows/release-sdl.yml) runs this.

SDL_PACKAGE_DIR := Libraries/Package

# $(call zip_library,<path>) zips a library with its folder at the root, keeping symbolic links.
zip_library = cd "$(dir $1)" && zip -qry "$(CURDIR)/$(SDL_PACKAGE_DIR)/$(notdir $1).zip" "$(notdir $1)"

.PHONY: sdl-package
sdl-package: sdl-headers-check sdl
	rm -rf "$(SDL_PACKAGE_DIR)"
	mkdir -p "$(SDL_PACKAGE_DIR)"
	$(call zip_library,$(FRAMEWORKS_DIR)/SDL3.xcframework)
	$(call zip_library,$(FRAMEWORKS_DIR)/SDL3_image.xcframework)
	$(call zip_library,$(FRAMEWORKS_DIR)/SDL3_ttf.xcframework)
	$(call zip_library,$(FRAMEWORKS_DIR)/SDL3_mixer.xcframework)
	$(call zip_library,$(ANDROID_BUNDLE))
	cp Docs/THIRD_PARTY_NOTICES.md "$(SDL_PACKAGE_DIR)"
	cd "$(SDL_PACKAGE_DIR)" && shasum -a 256 *.zip > checksums.txt && cat checksums.txt
