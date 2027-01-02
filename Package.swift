// swift-tools-version: 6.2
import PackageDescription

/// The release that the SDL libraries are downloaded from. Update the checksums below along with it.
let sdlRelease = "sdl-libraries-1"

/// Set `MANGOS2D_LOCAL_SDL=1` to use the libraries built by `make sdl` instead, for example to test an
/// SDL update before publishing it.
let usesLocalSDL = Context.environment["MANGOS2D_LOCAL_SDL"] == "1"

func sdlLibrary(name: String, path: String, checksum: String) -> Target {
    if usesLocalSDL {
        return .binaryTarget(name: name, path: path)
    }
    let file = path.split(separator: "/").last!
    return .binaryTarget(
        name: name,
        url: "https://github.com/hartbit/Mangos2d/releases/download/\(sdlRelease)/\(file).zip",
        checksum: checksum
    )
}

let package = Package(
    name: "Mangos2d",
    platforms: [
        .macOS(.v15),
        .iOS(.v18),
        .custom("android", versionString: "24"),
    ],
    products: [
        // Not `.dynamic`: on Android, SwiftPM would then build every dependency shared with the game
        // as a separate `.so` file, which the game would have to ship.
        .library(
            name: "Mangos2d",
            targets: ["Mangos2d"]
        ),
        .library(
            name: "SDL",
            targets: ["SDL"]
        ),
        // Lets games run the tool with `swift run pack-sprites`. See Docs/SPRITE_SHEETS.md.
        .executable(
            name: "pack-sprites",
            targets: ["SpriteSheetPacker"]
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
                "SpriteSheetPacker",
                .product(name: "Numerics", package: "swift-numerics"),
                .product(name: "Mockable", package: "mockable"),
            ],
            resources: [.copy("Assets")]
        ),
        // Packs a folder of image files into sprite sheets.
        .executableTarget(
            name: "SpriteSheetPacker",
            dependencies: ["SDL", "SDLImage"]
        ),
        .testTarget(
            name: "SpriteSheetPackerTests",
            dependencies: ["SpriteSheetPacker"]
        ),
        // Offline tool: regenerates the pinned Unicode property tables consumed
        // by `LineBreaker` from the vendored UCD files. Not part of any product;
        // run manually on a Unicode bump via `swift run UnicodeTableGenerator`.
        .executableTarget(name: "UnicodeTableGenerator"),
        // The SDL targets hold copies of the SDL headers, made by `make sdl-headers`. See
        // Docs/SDL_LIBRARIES.md.
        .target(
            name: "SDL",
            dependencies: [
                .byName(name: "SDL3", condition: .when(platforms: [.iOS, .macOS])),
                .byName(name: "SDLAndroid", condition: .when(platforms: [.android])),
            ],
            linkerSettings: [
                // Lets apps that call SDL themselves, such as from `main.c`, link it.
                .linkedFramework("SDL3", .when(platforms: [.iOS, .macOS])),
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
        sdlLibrary(
            name: "SDL3",
            path: "Libraries/Frameworks/SDL3.xcframework",
            checksum: "f30207e4a651f0d599e6d2128e4afbee6faa01bce3629fa4da9f67f90e4fc332"
        ),
        .target(
            name: "SDLImage",
            dependencies: [
                "SDL",
                .byName(name: "SDL3_image", condition: .when(platforms: [.iOS, .macOS])),
                .byName(name: "SDLAndroid", condition: .when(platforms: [.android])),
            ]
        ),
        sdlLibrary(
            name: "SDL3_image",
            path: "Libraries/Frameworks/SDL3_image.xcframework",
            checksum: "7e2440db21db0031258034fbd28f855efdf4c33095f91807072e9769ed7dc64a"
        ),
        .target(
            name: "SDLTTF",
            dependencies: [
                "SDL",
                .byName(name: "SDL3_ttf", condition: .when(platforms: [.iOS, .macOS])),
                .byName(name: "SDLAndroid", condition: .when(platforms: [.android])),
            ]
        ),
        sdlLibrary(
            name: "SDL3_ttf",
            path: "Libraries/Frameworks/SDL3_ttf.xcframework",
            checksum: "70ca10ad70e680928bb9f3b354c036270ba94caeffb916666436817ff25a794e"
        ),
        .target(
            name: "SDLMixer",
            dependencies: [
                "SDL",
                .byName(name: "SDL3_mixer", condition: .when(platforms: [.iOS, .macOS])),
                .byName(name: "SDLAndroid", condition: .when(platforms: [.android])),
            ]
        ),
        sdlLibrary(
            name: "SDL3_mixer",
            path: "Libraries/Frameworks/SDL3_mixer.xcframework",
            checksum: "a03ca13c64c36e5e05378c3e50bde08b7c733e09c96d58b651859ab6a3f639f5"
        ),
        sdlLibrary(
            name: "SDLAndroid",
            path: "Libraries/SDLAndroid.artifactbundle",
            checksum: "c2f04a27b8631c3fb937a4fe7af271e14aa2d58f0fbd960a363546f07210b9af"
        ),
    ]
)
