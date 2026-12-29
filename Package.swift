// swift-tools-version: 6.2
import PackageDescription

let package = Package(
    name: "Mangos2d",
    platforms: [
        .macOS(.v15),
        .iOS(.v18),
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
            swiftSettings: [
                .define("MOCKING", .when(configuration: .debug))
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
        // The SDL targets hold copies of the SDL headers, made by `make sdl-headers`. The libraries
        // are built by `make sdl`. See Docs/SDL_LIBRARIES.md.
        .target(
            name: "SDL",
            dependencies: [
                .byName(name: "SDL3", condition: .when(platforms: [.iOS, .macOS])),
                .byName(name: "SDLAndroid", condition: .when(platforms: [.android])),
            ],
            linkerSettings: [
                // The system libraries SDL needs, as it's linked statically on Android.
                .linkedLibrary("m", .when(platforms: [.android])),
                .linkedLibrary("OpenSLES", .when(platforms: [.android])),
                .linkedLibrary("dl", .when(platforms: [.android])),
                .linkedLibrary("log", .when(platforms: [.android])),
                .linkedLibrary("android", .when(platforms: [.android])),
                .linkedLibrary("GLESv1_CM", .when(platforms: [.android])),
                .linkedLibrary("GLESv2", .when(platforms: [.android])),
            ]
        ),
        .binaryTarget(
            name: "SDL3",
            path: "Libraries/Frameworks/SDL3.xcframework"
        ),
        .target(
            name: "SDLImage",
            dependencies: [
                "SDL",
                .byName(name: "SDL3_image", condition: .when(platforms: [.iOS, .macOS])),
                .byName(name: "SDLAndroid", condition: .when(platforms: [.android])),
            ]
        ),
        .binaryTarget(
            name: "SDL3_image",
            path: "Libraries/Frameworks/SDL3_image.xcframework"
        ),
        .target(
            name: "SDLTTF",
            dependencies: [
                "SDL",
                .byName(name: "SDL3_ttf", condition: .when(platforms: [.iOS, .macOS])),
                .byName(name: "SDLAndroid", condition: .when(platforms: [.android])),
            ]
        ),
        .binaryTarget(
            name: "SDL3_ttf",
            path: "Libraries/Frameworks/SDL3_ttf.xcframework"
        ),
        .target(
            name: "SDLMixer",
            dependencies: [
                "SDL",
                .byName(name: "SDL3_mixer", condition: .when(platforms: [.iOS, .macOS])),
                .byName(name: "SDLAndroid", condition: .when(platforms: [.android])),
            ]
        ),
        .binaryTarget(
            name: "SDL3_mixer",
            path: "Libraries/Frameworks/SDL3_mixer.xcframework"
        ),
        .binaryTarget(
            name: "SDLAndroid",
            path: "Libraries/SDLAndroid.artifactbundle"
        ),
    ]
)
