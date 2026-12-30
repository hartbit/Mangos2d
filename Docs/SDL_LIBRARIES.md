# SDL libraries

Mangos2d uses SDL, SDL_image, SDL_ttf and SDL_mixer. `Package.swift` downloads them already built,
from [a GitHub release](https://github.com/hartbit/Mangos2d/releases), so there's nothing to build
before using Mangos2d.

The first download may open a macOS prompt for your github.com password, because SwiftPM looks for a
saved login. The build waits until you answer it. No login is needed, so you can avoid the prompt with
`swift build --disable-keychain`.

## Building the libraries

You only need this to update SDL or to change how it's built:

```bash
make sdl                                 # Build the libraries for all platforms
MANGOS2D_LOCAL_SDL=1 swift build         # Use them, instead of the published ones
```

`make sdl` needs a Mac, with the requirements of both platforms below. `make clean` removes the
libraries. Both platforms must be built to use them, as SwiftPM checks that all the libraries exist.

It first downloads the SDL sources to `Dependencies/`, which is gitignored. The releases to use are
listed in [Make/Sources.mk](../Make/Sources.mk). They aren't git submodules because SwiftPM would
download those (over 1 GB) for every game that uses Mangos2d.

The SDL headers are in git, in `Sources/SDL*/include`. They are copies of those in
`Dependencies/`, so that games find them without downloading the SDL sources.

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

Xcode builds each framework inside the library's sources. `make` then copies it to
`Libraries/Frameworks`, where `MANGOS2D_LOCAL_SDL=1` looks for it. Both are gitignored.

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

`make sdl-android` builds the libraries for arm64-v8a. They are only rebuilt when
`Make/Sources.mk` or `Make/Android.mk` changes. Run `make clean` first after changing NDK.

Once `make sdl` has run, build Mangos2d with these libraries:

```bash
MANGOS2D_LOCAL_SDL=1 swift build --swift-sdk aarch64-unknown-linux-android28
```

### Locations

Each library is built in `Dependencies/<library>/build/android`. `make` then packs them into
`Libraries/SDLAndroid.artifactbundle`, where `MANGOS2D_LOCAL_SDL=1` looks for it. Both are gitignored.

### In a game

Mangos2d, SDL and their dependencies are linked into the game's own library, so there are no
separate `libMangos2d.so` or `libSDL3*.so` files to package or to list in
`SDLActivity.getLibraries()`. The game must still ship the Swift runtime.

Build the game as a single `.dynamic` library product.

The libraries keep their debug symbols, which makes the game's library large. The Android
Gradle plugin removes them from the app when it packages it.

## Publishing the libraries

The "Release SDL libraries" [workflow](../.github/workflows/release-sdl.yml) builds the libraries
on GitHub and publishes them as a release. Run it from the Actions tab. It only appears there once
it's on the `main` branch.

- Each release contains all four libraries, and is tagged `sdl-libraries-1`, `sdl-libraries-2` and so
  on. The workflow picks the next number. The number isn't an SDL version: the title and notes of the
  release list the version of each library.
- Mangos2d's own releases use tags such as `0.1.0`. SwiftPM ignores the SDL ones, as they aren't
  version numbers.
- Never replace the files of a release, or delete one that Mangos2d uses. Released versions of
  Mangos2d refer to them by checksum, and would stop building.

Don't publish libraries built on your own computer: the debug symbols of the XCFrameworks contain
local paths such as `/Users/<name>`. To check the zips without publishing them, run
`make sdl-package`, which creates them in `Libraries/Package`.

## Updating SDL

1. Change the version and commit of the library in [Make/Sources.mk](../Make/Sources.mk).
2. Copy the new headers with `make sdl-headers`, and commit them.
3. Rebuild the libraries with `make sdl`, and test them with `MANGOS2D_LOCAL_SDL=1`.
4. Check that [THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md) still matches what the libraries
   contain. The licenses are quoted from the sources, so copy any changed copyright years or
   terms, and add an entry for each newly bundled library.
5. In Android games, update SDL's Java files (`org/libsdl/app`) from
   `Dependencies/SDL/android-project`. SDL refuses to start if their version doesn't match the
   native library's.
6. Push the changes to a branch, and [publish the libraries](#publishing-the-libraries) from it.
7. Change `sdlRelease` and the checksums in `Package.swift`. The release notes list the checksums.
8. Merge the branch. The headers and the downloaded libraries then change together.
