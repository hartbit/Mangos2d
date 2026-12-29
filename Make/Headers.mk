# Copies the SDL headers from the submodules in Dependencies/ to the C targets in Sources/. The
# copies are in git, so that games using Mangos2d find the headers without the submodules.

# $(call for_each_header_dir,<command>) runs a command on each header folder and its copy.
define for_each_header_dir
	$1 Dependencies/SDL/include/SDL3 Sources/SDL/include/SDL3
	$1 Dependencies/SDL_image/include/SDL3_image Sources/SDLImage/include/SDL3_image
	$1 Dependencies/SDL_ttf/include/SDL3_ttf Sources/SDLTTF/include/SDL3_ttf
	$1 Dependencies/SDL_mixer/include/SDL3_mixer Sources/SDLMixer/include/SDL3_mixer
endef

.PHONY: sdl-headers
sdl-headers:
	rm -rf Sources/SDL*/include/SDL3*
	$(call for_each_header_dir,cp -R)

.PHONY: sdl-headers-check
sdl-headers-check:
	@echo "Checking the SDL headers in Sources. If they differ, run: make sdl-headers"
	$(call for_each_header_dir,@diff -r)

# $(call header_version,<header>) reads a version such as 3.4.22 from an SDL header.
header_version = $(shell awk '/_(MAJOR|MINOR|MICRO)_VERSION +[0-9]+/ { printf "%s%s", separator, $$3; separator = "." }' $1)

SDL_VERSION = $(call header_version,Dependencies/SDL/include/SDL3/SDL_version.h)
SDL_IMAGE_VERSION = $(call header_version,Dependencies/SDL_image/include/SDL3_image/SDL_image.h)
SDL_TTF_VERSION = $(call header_version,Dependencies/SDL_ttf/include/SDL3_ttf/SDL_ttf.h)
SDL_MIXER_VERSION = $(call header_version,Dependencies/SDL_mixer/include/SDL3_mixer/SDL_mixer.h)

.PHONY: sdl-versions
sdl-versions:
	@echo "SDL $(SDL_VERSION)"
	@echo "SDL_image $(SDL_IMAGE_VERSION)"
	@echo "SDL_ttf $(SDL_TTF_VERSION)"
	@echo "SDL_mixer $(SDL_MIXER_VERSION)"
