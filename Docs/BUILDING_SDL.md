# Building the SDL libraries

Mangos2d uses SDL, SDL_image, SDL_ttf and SDL_mixer. The built libraries aren't in git, so build
them before building Mangos2d. They come from the submodules in `Dependencies/`, and are built
differently for each platform:

| | iOS and macOS | Android |
| --- | --- | --- |
| Command | `make ios-sdl` | `make android-sdl` |
| Result | XCFrameworks in `Libraries/Frameworks` | `.so` files in `Dependencies/<library>/build/android` |
| Make rules | [Make/iOS.mk](../Make/iOS.mk) | [Make/Android.mk](../Make/Android.mk) |

Both need the submodules, including the nested ones. If you didn't clone the repository with
`--recurse-submodules`, get them with:

```bash
git submodule update --init --recursive
```

`make sdl` builds the libraries for all platforms, and `make clean` removes them. Run `make help` to
see all available targets.

## iOS and macOS

### Requirements

- Xcode with command line tools installed

### Building

```bash
make ios-sdl    # Build SDL3, SDL3_image, SDL3_ttf and SDL3_mixer
make ios-clean  # Remove them
```

### Locations

Xcode builds each framework inside its submodule. `make` then copies it to `Libraries/Frameworks`,
where `Package.swift` looks for it. Both are gitignored.

| Built in | Copied to |
| --- | --- |
| `Dependencies/SDL/Xcode/SDL/build/SDL3.xcframework` | `Libraries/Frameworks/SDL3.xcframework` |
| `Dependencies/SDL_image/Xcode/build/SDL3_image.xcframework` | `Libraries/Frameworks/SDL3_image.xcframework` |
| `Dependencies/SDL_ttf/Xcode/build/SDL3_ttf.xcframework` | `Libraries/Frameworks/SDL3_ttf.xcframework` |
| `Dependencies/SDL_mixer/Xcode/build/SDL3_mixer.xcframework` | `Libraries/Frameworks/SDL3_mixer.xcframework` |

## Android

### Requirements

- CMake
- The Android NDK used with the Swift SDK for Android, with the `ANDROID_NDK_HOME` environment
  variable set to its folder

### Building

```bash
make android-sdl    # Build SDL3, SDL3_image, SDL3_ttf and SDL3_mixer for arm64-v8a
make android-clean  # Remove them
```

A library is rebuilt from scratch when its submodule moves to another release or when
`Make/Android.mk` changes. Run `make android-clean` first after changing NDK.

SwiftPM checks that the XCFrameworks exist even when building for Android, so run `make ios-sdl` too.
Then build Mangos2d itself with:

```bash
swift build --swift-sdk aarch64-unknown-linux-android28
```

### Locations

The libraries stay in their submodule, where they're gitignored:
`Dependencies/<library>/build/android/lib/arm64-v8a`. `Package.swift` links against them there.

## Updating SDL

After updating a submodule or changing its build options:

1. Rebuild the libraries for both platforms with `make sdl`.
2. Check that [THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md) still matches what the libraries
   contain. The licenses are quoted from the submodules, so copy any changed copyright years or
   terms, and add an entry for each newly bundled library.
3. In Android games, update SDL's Java files (`org/libsdl/app`) from
   `Dependencies/SDL/android-project`. SDL refuses to start if their version doesn't match the
   native library's.
