# Roadmap

What's left to do before Mangos2d 1.0. Milestones are in suggested order: the example project,
guides and CI all depend on Mangos2d working as a git dependency on Android.

## 1. Third-party notices

Required before the repository goes public.

- [x] Add a `Docs/THIRD_PARTY_NOTICES.md` covering SDL, SDL_image, SDL_ttf, SDL_mixer, the libraries
      they bundle (FreeType, HarfBuzz, libpng...), the Swift package dependencies and the Unicode
      data files.
- [x] Explain in the docs which notices a game must include when it ships.

## 2. Git dependency

Goal: adding Mangos2d by URL and version is enough to build for iOS and Android. This works
since `0.1.0`.

- [x] Update the SDL libraries to their latest stable releases, before publishing any binaries:
      SDL 3.4.22, SDL_image 3.4.10, SDL_mixer 3.2.6 and SDL_ttf 3.2.2.
- [x] Check the updated SDL libraries on an iOS and an Android device. GraviMaze's
      `android-default-swift-build` branch has the rebuilt Android libraries and matching Java files.
- [x] Move the Android build of the SDL libraries from GraviMaze's `Make/Android.mk` into this
      repository.

      **Decided:** SDL_mixer is built without mpg123, libgme and MIDI. None is needed, and the Apple
      frameworks don't include them either.
      - mpg123 is LGPL, and dr_mp3 already decodes MP3 on both platforms.
      - libgme is LGPL, and only plays music from old consoles (NSF, SPC, GBS, VGM...).
      - MIDI uses TiMidity, whose Artistic License adds conditions to publishing prebuilt libraries.
        It also needs instrument files that Mangos2d doesn't provide.

      Builds with these flags decode MP3 correctly on macOS and on Android (checked on an emulator):
  - [x] Add `make android-sdl` (now `make sdl-android`), which also replaces libraries
        built by an earlier version or configuration.
  - [x] Remove the TiMidity entry from `Docs/THIRD_PARTY_NOTICES.md`.
  - [x] Merge GraviMaze's `android-default-swift-build` branch, which calls `make android-sdl` in this
        repository instead of building SDL itself.
  - [x] Check that MP3 playback still works on an Android device.
- [x] Ship prebuilt SDL libraries for all platforms, outside git. A fresh checkout couldn't build
      until `make sdl` was run for both platforms, which only a Mac can do.

      **Decided:** they are published as GitHub releases of their own, tagged `sdl-libraries-1`,
      before tagging Mangos2d: `Package.swift` must contain their checksums at the tagged commit.
      GitHub builds them, so their debug symbols contain no local paths such as `/Users/<name>`.
  - [x] Build the Android libraries as static libraries, the only kind SwiftPM can download. They
        end up inside the game's own `.so`.
  - [x] Copy the SDL headers into `Sources`, so games find them without the SDL sources.
  - [x] Add `make sdl-package` and a workflow that publishes the libraries.
  - [x] Update GraviMaze, which packaged the four SDL `.so` files that this replaces. Checked on an
        Android emulator.
  - [x] Make the repository public. SwiftPM can't download the files of a private one without
        credentials.
  - [x] Run the workflow, then check the published files for local paths.
  - [x] Use the published files in `Package.swift`, with their URLs and checksums.
- [x] Stop consumers from downloading the SDL submodules. SwiftPM fetched them recursively (over
      1 GB), even for iOS-only games. They are replaced by a list of pinned SDL releases, which
      `make sdl` downloads.
- [x] Stop games from having to ship Mangos2d's dependencies. SwiftPM built those that the game also
      uses as separate `.so` files on Android (Parsing, Mockable, SDL, CasePaths,
      IssueReporting...), because both Mangos2d and the game were dynamic libraries. Mangos2d no
      longer is, so everything ends up in the game's own library. Checked with GraviMaze on an iOS
      simulator and an Android emulator.
  - [x] Update GraviMaze along with this change: remove `libMangos2d.so` and its dependencies from
        `Android.mk`, and `"Mangos2d"` from `GraviMazeActivity.getLibraries()`.
- [x] Consider removing the dependencies that games get through Mangos2d without needing them.

      **Decided:** Mockable and swift-parsing both stay.
      - Limiting Mockable to the tests works, but only by repeating every mocked protocol in the
        tests, as `@Mockable` must be attached to the protocol's declaration. That's too cumbersome
        to maintain.
      - Replacing swift-parsing, which only `BMFont.swift` uses, with a handwritten parser would make
        a small game's stripped Android library 0.8 MB smaller (8.5 MB to 7.7 MB). It wouldn't make
        builds faster, as Mockable needs swift-syntax too.
- [x] Tag a first release (`0.1.0`) and follow semantic versioning.
- [x] Switch GraviMaze to the git dependency as a real-world check. Its Makefile, `Android.mk` and
      Xcode project also referenced `../Mangos2d` directly. Checked on an iOS simulator and an
      Android emulator.

## 3. Older OS versions

Goal: lower the minimum from iOS 26 to iOS 18 (and macOS 26 to macOS 15), if the impact on
rendering performance is negligible. **Decided:** performance comes first. If the impact is more
than negligible, `InlineArray` and `span` stay, and so does the iOS 26 minimum.

**Result:** the impact is negligible, so the minimums are now iOS 18, macOS 15 and Android 7 (API 24).
The only blocker was `Misc/RenderComponent.swift`, which now stores its vertices in a tuple instead of
an `InlineArray`. With 10,000 sprites, the CPU time per sprite was the same within measurement noise,
on a Mac and on an Android emulator. The benchmark was temporary and has been removed.

- [x] Measure rendering with a benchmark (many sprites, release build), with `InlineArray` as the
      baseline.
- [x] Try removing `InlineArray` and `span` in favour of fixed inline storage.
- [x] Compare with the baseline, and keep the change only if the performance impact is negligible.
- [x] Lower the platforms in `Package.swift` and in the Template.
- [ ] Test on iOS 18, not only build for it. This needs a device: Xcode 27.3 can't download an iOS 18
      simulator.
- [x] Choose the oldest Android version: API 24. The Swift 6.4.4 SDK supports API 23 at the oldest.
      The test suite gives the same results on API 23, 24 and 36 emulators, and a small scene renders
      on 23 and 24. Not yet checked on a device.
- [x] Lower GraviMaze's native build from API 28 to its `minSdkVersion` of 24. It crashed at launch on
      Android 7, which ignores the relocation format used from API 28. Checked on API 24 and 36
      emulators.
- [x] Fix the `ViewportTests` that fail on Android (20 issues, on every version).

## 4. Example project

Goal: clone the repository and run a small game on iOS and Android with one command each.
GraviMaze has the up-to-date, working setup to copy from.

- [ ] Rebuild the Template's Android project. It targets Swift 6.1.2, calls `GraviMaze_*`
      functions, loads `libGraviMazeShared.so`, doesn't include SDL_ttf or SDL_mixer, and has
      outdated SDL Java files. It must also call `installSDLMainExecutor()` before its first
      `@MainActor` function, or the game crashes at launch.
- [ ] Remove old framework references from the Template's Xcode project, and check that it builds.
- [ ] Turn the Template into a small playable game showing sprites, touch, actions, audio, text and
      a scene transition.
- [ ] Move reusable Android code into Mangos2d so games don't copy it: SDL's Java files, the
      Gradle/NDK setup and support for 16 KB memory pages.
- [ ] Support the x86_64 Android emulator and building on Linux. Only arm64 and macOS work today.

## 5. Documentation

- [ ] Write a `README.md`: screenshot or GIF, features, requirements, installation, quick start.
- [ ] Document every public declaration. About 66% are covered; the main gaps are `BMFont`,
      `TTFFont`, `RenderComponent`, `Matrix` and `Logging`.
- [ ] Add a DocC catalog and publish it on GitHub Pages or the Swift Package Index.
- [ ] Write guides:
  - [ ] Setting up an iOS game
  - [ ] Setting up an Android game
  - [ ] Core concepts: director, scenes, nodes, actions and transitions
  - [ ] Assets and `@2x`/`@3x` resolution variants
  - [x] Sprite sheets, with the `pack-sprites` command (`Docs/SPRITE_SHEETS.md`)
  - [ ] Fonts and localization
  - [ ] Releasing on the App Store and Google Play
- [x] Correct `CLAUDE.md`, which still referred to `Dependencies/SDL3*` paths.

## 6. API and quality

- [ ] Review everything that is `public` before 1.0, as changing it later breaks games.
- [ ] Replace `try!` where a game can cause the failure, such as a missing image, font or sound,
      with a thrown error or a clear message.
- [x] Use one Swift version everywhere: this repository and GraviMaze both pin 6.4.4.
- [ ] Resolve the `TODO`s in `Node.swift` (reparenting) and `LabelNode.swift` (letter spacing, which
      waits on SDL_ttf 3.4).

## 7. Project upkeep

- [ ] Add CI that runs the tests, builds the example for iOS and Android, and builds an empty
      project that uses Mangos2d as a git dependency.
- [ ] Fail CI when a public declaration has no documentation.
- [ ] Automate Mangos2d's own releases, including the changelog.
- [ ] Add `CHANGELOG.md`, `CONTRIBUTING.md`, `CODE_OF_CONDUCT.md` and `SECURITY.md`.
- [ ] Add issue and pull request templates.
- [ ] State the project's scope: supported platforms, API stability and the level of support to
      expect.
