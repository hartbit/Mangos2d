// swift-tools-version: 6.2
import PackageDescription

let package = Package(
    name: "Mangos2d",
    platforms: [
        .macOS(.v26),
        .iOS(.v26),
        .custom("android", versionString: "24"),
    ],
    products: [
        .library(
            name: "Mangos2d",
            type: .dynamic,
            targets: ["Mangos2d"]
        ),
        .library(
            name: "SDL",
            targets: ["SDL"]
        ),
    ],
    dependencies: [
        .package(url: "https://github.com/apple/swift-system", from: "1.6.2"),
        .package(url: "https://github.com/apple/swift-numerics", from: "1.0.0"),
        .package(url: "https://github.com/apple/swift-algorithms", from: "1.2.1"),
        .package(url: "https://github.com/pointfreeco/swift-parsing", from: "0.14.1"),
        .package(url: "https://github.com/Kolos65/Mockable.git", from: "0.4.0"),
    ],
    targets: [
        .target(
            name: "Mangos2d",
            dependencies: [
                "SDL",
                "SDLImage",
                "SDLTTF",
                "SDLMixer",
                .product(name: "SystemPackage", package: "swift-system"),
                .product(name: "Algorithms", package: "swift-algorithms"),
                .product(name: "Parsing", package: "swift-parsing"),
                .product(name: "Mockable", package: "mockable"),
            ],
            cSettings: [
                .headerSearchPath(
                    "../../Dependencies/SDL/include",
                    .when(platforms: [.android])
                ),
                .headerSearchPath(
                    "../../Dependencies/SDL_image/include",
                    .when(platforms: [.android])
                ),
                .headerSearchPath(
                    "../../Dependencies/SDL_ttf/include",
                    .when(platforms: [.android])
                ),
                .headerSearchPath(
                    "../../Dependencies/SDL_mixer/include",
                    .when(platforms: [.android])
                ),
            ],
            swiftSettings: [
                .define("MOCKING", .when(configuration: .debug))
            ],
            linkerSettings: [
                .linkedLibrary("SDL3", .when(platforms: [.android])),
                .linkedLibrary("SDL3_image", .when(platforms: [.android])),
                .linkedLibrary("SDL3_ttf", .when(platforms: [.android])),
                .linkedLibrary("SDL3_mixer", .when(platforms: [.android])),
                .unsafeFlags(
                    [
                        "-L",
                        "\(Context.packageDirectory)/Dependencies/SDL/build/android/lib/arm64-v8a",
                        "-L",
                        "\(Context.packageDirectory)/Dependencies/SDL_image/build/android/lib/arm64-v8a",
                        "-L",
                        "\(Context.packageDirectory)/Dependencies/SDL_ttf/build/android/lib/arm64-v8a",
                        "-L",
                        "\(Context.packageDirectory)/Dependencies/SDL_mixer/build/android/lib/arm64-v8a",
                    ], .when(platforms: [.android])),
                // Set DT_SONAME at link time. SwiftPM emits the Android .so with no
                // soname, so dependents record a DT_NEEDED and Play/loaders resolve it
                // by name. This used to be patched in afterwards with
                // `patchelf --set-soname`, but patchelf relocates .dynstr/.dynamic into
                // an appended PT_LOAD, and strict/new bionic (Android 15/16) rejects the
                // result with "empty/missing DT_HASH/DT_GNU_HASH". Setting it here keeps
                // the ELF layout clean.
                .unsafeFlags(["-Xlinker", "-soname", "-Xlinker", "libMangos2d.so"], .when(platforms: [.android])),
            ]
        ),
        .testTarget(
            name: "Mangos2dTests",
            dependencies: [
                "Mangos2d",
                .product(name: "Numerics", package: "swift-numerics"),
                .product(name: "Mockable", package: "mockable"),
            ],
            resources: [.copy("Assets")]
        ),
        // Offline tool: regenerates the pinned Unicode property tables consumed
        // by `LineBreaker` from the vendored UCD files. Not part of any product;
        // run manually on a Unicode bump via `swift run UnicodeTableGenerator`.
        .executableTarget(name: "UnicodeTableGenerator"),
        .target(
            name: "SDL",
            dependencies: [
                .byName(name: "SDL3", condition: .when(platforms: [.iOS, .macOS]))
            ],
            cSettings: [
                .headerSearchPath(
                    "Sources/SDL3.xcframework/ios-arm64/Headers",
                    .when(platforms: [.iOS])
                ),
                .headerSearchPath(
                    "Sources/SDL3.xcframework/macos-arm64_x86_64/Headers",
                    .when(platforms: [.iOS])
                ),
                .headerSearchPath(
                    "../../Dependencies/SDL/include",
                    .when(platforms: [.android])
                ),
            ],
        ),
        .binaryTarget(
            name: "SDL3",
            path: "Libraries/Frameworks/SDL3.xcframework"
        ),
        .target(
            name: "SDLImage",
            dependencies: [
                .byName(name: "SDL3_image", condition: .when(platforms: [.iOS, .macOS]))
            ],
            cSettings: [
                .headerSearchPath(
                    "Sources/SDL3_image.xcframework/ios-arm64/Headers",
                    .when(platforms: [.iOS])
                ),
                .headerSearchPath(
                    "Sources/SDL3_image.xcframework/macos-arm64_x86_64/Headers",
                    .when(platforms: [.iOS])
                ),
                .headerSearchPath(
                    "../../Dependencies/SDL/include",
                    .when(platforms: [.android])
                ),
                .headerSearchPath(
                    "../../Dependencies/SDL_image/include",
                    .when(platforms: [.android])
                ),
            ],
        ),
        .binaryTarget(
            name: "SDL3_image",
            path: "Libraries/Frameworks/SDL3_image.xcframework"
        ),
        .target(
            name: "SDLTTF",
            dependencies: [
                .byName(name: "SDL3_ttf", condition: .when(platforms: [.iOS, .macOS]))
            ],
            cSettings: [
                .headerSearchPath(
                    "Sources/SDL3_ttf.xcframework/ios-arm64/Headers",
                    .when(platforms: [.iOS])
                ),
                .headerSearchPath(
                    "Sources/SDL3_ttf.xcframework/macos-arm64_x86_64/Headers",
                    .when(platforms: [.iOS])
                ),
                .headerSearchPath(
                    "../../Dependencies/SDL/include",
                    .when(platforms: [.android])
                ),
                .headerSearchPath(
                    "../../Dependencies/SDL_ttf/include",
                    .when(platforms: [.android])
                ),
            ],
        ),
        .binaryTarget(
            name: "SDL3_ttf",
            path: "Libraries/Frameworks/SDL3_ttf.xcframework"
        ),
        .target(
            name: "SDLMixer",
            dependencies: [
                .byName(name: "SDL3_mixer", condition: .when(platforms: [.iOS, .macOS]))
            ],
            cSettings: [
                .headerSearchPath(
                    "Sources/SDL3_mixer.xcframework/ios-arm64/Headers",
                    .when(platforms: [.iOS])
                ),
                .headerSearchPath(
                    "Sources/SDL3_mixer.xcframework/macos-arm64_x86_64/Headers",
                    .when(platforms: [.iOS])
                ),
                .headerSearchPath(
                    "../../Dependencies/SDL/include",
                    .when(platforms: [.android])
                ),
                .headerSearchPath(
                    "../../Dependencies/SDL_mixer/include",
                    .when(platforms: [.android])
                ),
            ],
        ),
        .binaryTarget(
            name: "SDL3_mixer",
            path: "Libraries/Frameworks/SDL3_mixer.xcframework"
        ),
    ]
)
