# SDL3 Frameworks

This project uses SDL3 XCFrameworks built from the submodules in `Dependencies/`.

## Building Frameworks

The SDL3 frameworks are gitignored in their original SDL submodule locations but can be built and copied to a committable location using the Makefile:

```bash
# Build all frameworks
make frameworks

# Or build individually
make sdl-framework        # Build SDL3.xcframework
make sdl-image-framework  # Build SDL3_image.xcframework
make sdl-ttf-framework    # Build SDL3_ttf.xcframework
make sdl-mixer-framework  # Build SDL3_mixer.xcframework

# Full setup from scratch
make setup
```

After copying a framework, `make` runs `Scripts/slim-xcframework.sh` on it. The script removes
debug symbols (`.dSYM`) and platforms the package doesn't support (tvOS), and fails if a local
path such as `/Users/<name>/...` is embedded in the result. If you need SDL symbols to
symbolicate a crash, build them from the submodules.

## Framework Locations

- **Source (gitignored)**: `Dependencies/SDL/Xcode/SDL/build/SDL3.xcframework`
- **Destination (committable)**: `Libraries/Frameworks/SDL3.xcframework`

- **Source (gitignored)**: `Dependencies/SDL_image/Xcode/build/SDL3_image.xcframework`
- **Destination (committable)**: `Libraries/Frameworks/SDL3_image.xcframework`

- **Source (gitignored)**: `Dependencies/SDL_ttf/Xcode/build/SDL3_ttf.xcframework`
- **Destination (committable)**: `Libraries/Frameworks/SDL3_ttf.xcframework`

- **Source (gitignored)**: `Dependencies/SDL_mixer/Xcode/build/SDL3_mixer.xcframework`
- **Destination (committable)**: `Libraries/Frameworks/SDL3_mixer.xcframework`

## Requirements

- Xcode with command line tools installed
- Initialized git submodules (`git submodule update --init --recursive`)

## Available Make Targets

Run `make help` to see all available targets.
