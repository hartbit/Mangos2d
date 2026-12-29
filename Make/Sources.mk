# The SDL releases that Mangos2d uses. Their sources are downloaded to Dependencies/, which isn't in
# git. They aren't git submodules because SwiftPM would download those (over 1 GB) for every game.
#
# To update a library, change both its version and its commit, then see "Updating SDL" in
# Docs/SDL_LIBRARIES.md. This command shows the commit of a release:
#   git ls-remote https://github.com/libsdl-org/SDL.git release-3.4.22

SDL_VERSION := 3.4.22
SDL_COMMIT := 4efb4a0d95e8187a77f2574d197e6843e483c5bf

SDL_IMAGE_VERSION := 3.4.10
SDL_IMAGE_COMMIT := 9c8724d8d375b5576571ab1da7dd4ae384406308

SDL_TTF_VERSION := 3.2.2
SDL_TTF_COMMIT := a1ce3670aec736ecbf0936c43f2f0cc53aa61e5b

SDL_MIXER_VERSION := 3.2.6
SDL_MIXER_COMMIT := 53390b72d605efddbd7385e6fcfcef592e9d82c0

# $(call fetch_sources,<library>,<version>,<commit>)
# Downloads a library, with the submodules it bundles (FreeType, zlib...), unless it's already there.
# The submodules are checked every time, in case an earlier download was interrupted.
define fetch_sources
	@set -e; dir="Dependencies/$1"; tag="release-$2"; \
	if [ ! -e "$$dir/.git" ]; then \
		git init -q "$$dir"; \
		git -C "$$dir" remote add origin "https://github.com/libsdl-org/$1.git"; \
	fi; \
	if ! git -C "$$dir" rev-parse -q --verify "$$tag^{commit}" > /dev/null; then \
		echo "Downloading $1 $2..."; \
		git -C "$$dir" fetch -q --depth 1 origin "refs/tags/$$tag:refs/tags/$$tag"; \
	fi; \
	if [ "$$(git -C "$$dir" rev-parse "$$tag^{commit}")" != "$3" ]; then \
		echo "Error: $1 $2 isn't commit $3. Check Make/Sources.mk."; \
		exit 1; \
	fi; \
	if [ "$$(git -C "$$dir" rev-parse -q --verify HEAD)" != "$3" ]; then \
		git -C "$$dir" checkout -q --detach "$3"; \
		git -C "$$dir" submodule --quiet sync --recursive; \
	fi; \
	git -C "$$dir" submodule --quiet update --init --recursive --depth 1 --jobs 8
endef

.PHONY: sdl-sources
sdl-sources:
	$(call fetch_sources,SDL,$(SDL_VERSION),$(SDL_COMMIT))
	$(call fetch_sources,SDL_image,$(SDL_IMAGE_VERSION),$(SDL_IMAGE_COMMIT))
	$(call fetch_sources,SDL_ttf,$(SDL_TTF_VERSION),$(SDL_TTF_COMMIT))
	$(call fetch_sources,SDL_mixer,$(SDL_MIXER_VERSION),$(SDL_MIXER_COMMIT))

.PHONY: sdl-versions
sdl-versions:
	@echo "SDL $(SDL_VERSION)"
	@echo "SDL_image $(SDL_IMAGE_VERSION)"
	@echo "SDL_ttf $(SDL_TTF_VERSION)"
	@echo "SDL_mixer $(SDL_MIXER_VERSION)"
