# Copies the SDL headers from Dependencies/ to the C targets in Sources/. The copies are in git,
# so that games using Mangos2d find the headers without downloading the SDL sources.

# $(call for_each_header_dir,<command>) runs a command on each header folder and its copy.
define for_each_header_dir
	$1 Dependencies/SDL/include/SDL3 Sources/SDL/include/SDL3
	$1 Dependencies/SDL_image/include/SDL3_image Sources/SDLImage/include/SDL3_image
	$1 Dependencies/SDL_ttf/include/SDL3_ttf Sources/SDLTTF/include/SDL3_ttf
	$1 Dependencies/SDL_mixer/include/SDL3_mixer Sources/SDLMixer/include/SDL3_mixer
endef

.PHONY: sdl-headers
sdl-headers: sdl-sources
	rm -rf Sources/SDL*/include/SDL3*
	$(call for_each_header_dir,cp -R)

.PHONY: sdl-headers-check
sdl-headers-check: sdl-sources
	@echo "Checking the SDL headers in Sources. If they differ, run: make sdl-headers"
	$(call for_each_header_dir,@diff -r)
