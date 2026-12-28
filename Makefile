# Makefile for building the SDL libraries. See Docs/BUILDING_SDL.md.

.PHONY: help
help:
	@echo "Available targets:"
	@echo "  sdl            - Build the SDL libraries for all platforms"
	@echo "  clean          - Remove the SDL libraries for all platforms"
	@echo "  ios-sdl        - Build the SDL XCFrameworks for iOS and macOS"
	@echo "  ios-clean      - Remove the SDL XCFrameworks"
	@echo "  android-sdl    - Build the SDL libraries for Android"
	@echo "  android-clean  - Remove the SDL libraries for Android"
	@echo "  help           - Show this help message (default)"

include Make/iOS.mk
include Make/Android.mk

.PHONY: sdl
sdl: ios-sdl android-sdl

.PHONY: clean
clean: ios-clean android-clean
