# Roadmap

What's left to do before Mangos2d 1.0. Milestones are in suggested order: the example project,
guides and CI all depend on Mangos2d working as a git dependency on Android.

## 1. Third-party notices

Required before the repository goes public.

- [x] Add a `THIRD_PARTY_NOTICES.md` covering SDL, SDL_image, SDL_ttf, SDL_mixer, the libraries
      they bundle (FreeType, HarfBuzz, libpng...), the Swift package dependencies and the Unicode
      data files.
- [x] Explain in the docs which notices a game must include when it ships.

## 2. Git dependency

Goal: adding Mangos2d by URL and version is enough to build for iOS and Android. Today this works
for iOS and macOS, but not for Android.

- [ ] Update the SDL libraries to their latest stable releases, before publishing any binaries.
      Check for newer ones when starting; as of 2026-12-27:

      | Library | Current | Latest stable |
      | --- | --- | --- |
      | SDL | 3.4.20 | 3.4.22 |
      | SDL_image | 3.4.8 | 3.4.10 |
      | SDL_mixer | 3.2.4 | 3.2.6 |
      | SDL_ttf | 3.2.2 | 3.2.2 (up to date) |

      Update the submodules, rebuild the XCFrameworks (`make frameworks`) and the Android
      libraries, sync SDL's Java files, then run the tests and check both platforms on a device.
- [ ] Move the Android build of the SDL libraries from GraviMaze's `Make/Android.mk` into this
      repository. While moving it, add these flags to the `cmake` configure command of SDL_mixer:

      ```make
      -DSDLMIXER_MP3_MPG123=OFF \
      -DSDLMIXER_GME=OFF \
      -DSDLMIXER_MIDI=OFF \
      ```

      **Decided:** none of the three is needed, and the Apple frameworks don't include them either.
      - mpg123 is LGPL, and dr_mp3 already decodes MP3 on both platforms.
      - libgme is LGPL, and only plays music from old consoles (NSF, SPC, GBS, VGM...).
      - MIDI uses TiMidity, whose Artistic License adds conditions to publishing prebuilt libraries.
        It also needs instrument files that Mangos2d doesn't provide.

      A macOS build with these flags decodes MP3 correctly; Android is still to be checked:
  - [ ] Delete `Dependencies/SDL_mixer/build/android` before rebuilding, as `make` skips libraries
        that already exist.
  - [ ] Check that MP3 playback still works on an Android device.
  - [ ] Remove the TiMidity entry from `THIRD_PARTY_NOTICES.md`.
- [ ] Ship prebuilt Android SDL libraries. The `.so` files that `Package.swift` links against
      aren't in git, so a fresh checkout can't link.
- [ ] Stop consumers from downloading the SDL submodules. SwiftPM fetches them recursively (over
      1 GB), even for iOS-only games. Vendoring the headers and moving the submodules out of the
      package is one option.
- [ ] Stop embedding Parsing and Mockable in the dynamic Mangos2d library. Games that also link
      them currently need `--build-system native` on Android.
- [ ] Limit Mockable to tests, so games don't depend on it.
- [ ] Tag a first release (`0.1.0`) and follow semantic versioning.
- [ ] Switch GraviMaze to the git dependency as a real-world check. Its Makefile, `Android.mk` and
      Xcode project also reference `../Mangos2d` directly.

## 3. Older OS versions

Goal: lower the minimum from iOS 26 to iOS 18 (and macOS 26 to macOS 15), if the impact on
rendering performance is negligible. **Decided:** performance comes first. If the impact is more
than negligible, `InlineArray` and `span` stay, and so does the iOS 26 minimum.

In a trial build for iOS 18, the only blocker found was `Misc/RenderComponent.swift`. It stores its
4 vertices and 6 indices in `InlineArray` and passes them to SDL through `span`, which avoids heap
allocations and copies. Both need iOS 26, so iOS 18 requires a replacement with the same benefits.
Fixing this may reveal other blockers.

- [ ] Add a rendering benchmark (many sprites, release build) and record the `InlineArray` results
      as the baseline.
- [ ] Try removing `InlineArray` and `span` in favour of fixed inline storage, such as a private struct or tuple of 4
      `SDL_Vertex`, passed to SDL with `withUnsafeBytes`. Don't use `Array`, which would add a heap
      allocation per component.
- [ ] Compare with the baseline, and keep the change only if the performance impact is negligible.
- [ ] If it was kept, lower the platforms in `Package.swift` and in the Template.
- [ ] Test on the oldest supported iOS version, not only build for it.
- [ ] Find the oldest practical Android version. `Package.swift` declares API 24, but GraviMaze
      builds its native code for API 28.

## 4. Example project

Goal: clone the repository and run a small game on iOS and Android with one command each.
GraviMaze has the up-to-date, working setup to copy from.

- [ ] Rebuild the Template's Android project. It targets Swift 6.1.2, calls `GraviMaze_*`
      functions, loads `libGraviMazeShared.so`, doesn't include SDL_ttf or SDL_mixer, and has
      outdated SDL Java files.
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
  - [ ] Sprite sheets with the TexturePacker exporter
  - [ ] Fonts and localization
  - [ ] Releasing on the App Store and Google Play
- [ ] Correct `CLAUDE.md`, which still refers to `Dependencies/SDL3*` paths.

## 6. API and quality

- [ ] Review everything that is `public` before 1.0, as changing it later breaks games.
- [ ] Replace `try!` where a game can cause the failure, such as a missing image, font or sound,
      with a thrown error or a clear message.
- [ ] Use one Swift version everywhere. This repository pins 6.3 and GraviMaze uses 6.4.
- [ ] Resolve the `TODO`s in `Node.swift` (reparenting) and `LabelNode.swift` (letter spacing, which
      waits on SDL_ttf 3.4).

## 7. Project upkeep

- [ ] Add CI that runs the tests, builds the example for iOS and Android, and builds an empty
      project that uses Mangos2d as a git dependency.
- [ ] Fail CI when a public declaration has no documentation.
- [ ] Automate releases: build the SDL binaries, publish them with checksums, update the changelog.
- [ ] Add `CHANGELOG.md`, `CONTRIBUTING.md`, `CODE_OF_CONDUCT.md` and `SECURITY.md`.
- [ ] Add issue and pull request templates.
- [ ] State the project's scope: supported platforms, API stability and the level of support to
      expect.
