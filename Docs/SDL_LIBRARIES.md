# SDL libraries

Mangos2d uses SDL, SDL_image, SDL_ttf and SDL_mixer. The built libraries aren't in git, so build
them before building Mangos2d:

```bash
git submodule update --init --recursive  # Get the sources, in Dependencies/
make sdl                                 # Build the libraries for all platforms
```

This needs a Mac, with the requirements of both platforms below. `make clean` removes the libraries.

Both platforms are needed even for a game that only targets one, as SwiftPM checks that all the
libraries exist. This will end once `Package.swift` downloads them from a release.

The SDL headers are in git, in `Sources/SDL*/include`. They are copies of those in the submodules, so
that games find them without having the submodules.

`make sdl` runs one step per platform. After changing the build options of one platform, you can run
its step alone:

| | Apple platforms | Android |
| --- | --- | --- |
| Command | `make sdl-apple` | `make sdl-android` |
| Result | XCFrameworks in `Libraries/Frameworks` | Static libraries in `Libraries/SDLAndroid.artifactbundle` |
| Make rules | [Make/Apple.mk](../Make/Apple.mk) | [Make/Android.mk](../Make/Android.mk) |

## Apple platforms

### Requirements

- Xcode with command line tools installed

### Building

`make sdl-apple` builds the XCFrameworks for iOS, macOS and tvOS. It rebuilds them every time.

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

`make sdl-android` builds the libraries for arm64-v8a. A library is only rebuilt when its submodule
moves to another release or when `Make/Android.mk` changes. Run `make clean` first after changing
NDK.

Once `make sdl` has run, build Mangos2d itself with:

```bash
swift build --swift-sdk aarch64-unknown-linux-android28
```

### Locations

Each library is built in `Dependencies/<library>/build/android`. `make` then packs them into
`Libraries/SDLAndroid.artifactbundle`, where `Package.swift` looks for it. Both are gitignored.

### In a game

SDL is linked into `libMangos2d.so`, so there are no separate `libSDL3*.so` files to package or to
list in `SDLActivity.getLibraries()`.

The libraries keep their debug symbols, which makes `libMangos2d.so` large. The Android Gradle
plugin removes them from the app when it packages it.

## Publishing the libraries

The "Release SDL libraries" [workflow](../.github/workflows/release-sdl.yml) builds the libraries
on GitHub and publishes them as a release. Run it from the Actions tab. It only appears there once
it's on the `main` branch.

- The tag combines the SDL version and a revision, such as `sdl-3.4.22-1`. To publish the same
  SDL version again, for example after updating only SDL_image, raise the revision.
  The workflow refuses to reuse a tag.
- Mangos2d's own releases use tags such as `0.1.0`. SwiftPM ignores the SDL ones, as they aren't
  version numbers.
- Never replace the files of a release. Released versions of Mangos2d refer to them by checksum, and
  would stop building.

Don't publish libraries built on your own computer: the debug symbols of the XCFrameworks contain
local paths such as `/Users/<name>`. To check the zips without publishing them, run
`make sdl-package`, which creates them in `Libraries/Package`.

## Updating SDL

After updating a submodule or changing its build options:

1. Copy the new headers with `make sdl-headers`, and commit them.
2. Rebuild the libraries for both platforms with `make sdl`.
3. Check that [THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md) still matches what the libraries
   contain. The licenses are quoted from the submodules, so copy any changed copyright years or
   terms, and add an entry for each newly bundled library.
4. In Android games, update SDL's Java files (`org/libsdl/app`) from
   `Dependencies/SDL/android-project`. SDL refuses to start if their version doesn't match the
   native library's.
5. Once the changes are on `main`, [publish the libraries](#publishing-the-libraries).
