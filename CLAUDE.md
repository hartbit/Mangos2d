# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Project Overview

Mangos2d is a custom 2D game engine built with Swift on top of SDL3, targeting iOS and Android platforms.

## Architecture

### Core Components

1. **Mangos2d Framework** (`Sources/Mangos2d/`): Custom 2D game engine with scene graph architecture
   - `Director.swift`: Singleton managing the main game loop, rendering, and window lifecycle
   - `Node.swift`: Base class for all scene graph objects with hierarchical management
   - `Scene.swift`: Root container for game scenes
   - `Action.swift`: Animation and behavior system for nodes
   - `Transition.swift`: Scene transition effects

### Platform Support

- **iOS**: Uses SDL3 XCFrameworks
- **Android**: Links Mangos2d and static SDL3 libraries into the game's own `.so`

`Package.swift` downloads both from a GitHub release. To use libraries built by `make sdl` instead, set `MANGOS2D_LOCAL_SDL=1` (see `Docs/SDL_LIBRARIES.md`).

### Key Patterns

- The `Director` class manages the main game loop using SDL3's callback-based architecture
- Scene graph pattern with `Node` hierarchy for organizing game objects
- C-compatible entry points (`@_cdecl`) bridge Swift code to SDL3's C callbacks
- Error handling through `sdlCall()` functions that convert SDL errors to Swift exceptions

## Development Commands

### Building
```bash
swift build                    # Build for current platform
swift build --configuration release  # Release build
```

### Testing
```bash
swift test                     # Run all tests
swift test --filter NodeTests # Run specific test class
```

## Project Structure

```
Sources/
├── Mangos2d/            # 2D game engine
│   ├── Actions/         # Animation system
│   ├── Nodes/           # Scene graph objects
│   └── Transitions/     # Scene transitions
├── SpriteSheetPacker/   # `pack-sprites` command, see Docs/SPRITE_SHEETS.md
└── SDL*/                # SDL wrapper modules

Dependencies/            # SDL3 sources and builds, downloaded by `make sdl` (not in git)
├── SDL/                # Core SDL3 library
├── SDL_image/          # Image loading
├── SDL_mixer/          # Audio
└── SDL_ttf/            # Fonts
```

## Important Notes

- The SDL3 releases to use are listed in `Make/Sources.mk`
- The headers in `Sources/SDL*/include/SDL3*` are copies: update them with `make sdl-headers`, never by hand
- The project uses Swift Package Manager with platform-specific configurations

## Testing Guidelines

This project uses Swift Testing framework (not XCTest). Follow these conventions when writing tests:

### Test Framework
- Import `Testing` instead of `XCTest`
- Use `@Test` attribute instead of functions starting with `test`
- Use `#expect()` instead of `XCTAssert*()`
- Structure tests with `struct` instead of `class`
- Use `@MainActor` for tests that work with UI components

### Test Structure
```swift
import Testing
import Mockable
@testable import Mangos2d

@MainActor
struct MyComponentTests {
    @Test
    func specificTestCase() async throws {
        // Test implementation
        #expect(condition)
    }
}
```

### Float Equality Testing
Use `.isApproximatelyEqual(to:)` for floating-point comparisons:
```swift
#expect(actualValue.isApproximatelyEqual(to: expectedValue))
#expect(actualValue.isApproximatelyEqual(to: expectedValue, absoluteTolerance: 0.001))
```

### Mocking
- **Prefer Mockable library** for protocol mocking when possible
- Import `Mockable` and use `MockProtocolName()` for protocol mocks
- Use `given()`, `willReturn()`, `verify()`, and `called()` for mock setup and verification
- Example:
```swift
let mockRenderer = MockRenderer()
given(mockRenderer).createTexture(fromSurface: .any).willReturn(mockTexture)
verify(mockRenderer).createTexture(fromSurface: .any).called(1)
```
- Fall back to existing mock helpers in `Tests/Mangos2dTests/TestHelpers.swift` for non-protocol types
- Use `createMockSDLTexture()` and `createMockSurface()` functions when needed

### Test Organization
- Place tests in `Tests/Mangos2dTests/` following the source structure
- Group related tests in nested structs (e.g., `AddChildTests`, `RemoveFromParentTests`)
- Use descriptive test names that explain the scenario being tested
