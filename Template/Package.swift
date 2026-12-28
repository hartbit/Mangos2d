// swift-tools-version: 6.2
import PackageDescription

let package = Package(
    name: "Game",
    platforms: [
        .macOS(.v15),
        .iOS(.v18),
        .custom("android", versionString: "24"),
    ],
    products: [
        .library(
            name: "GameShared",
            type: .dynamic,
            targets: ["GameShared"]
        ),
    ],
    dependencies: [
        .package(path: ".."),
    ],
    targets: [
        .target(
            name: "GameShared",
            dependencies: [
                .product(name: "Mangos2d", package: "Mangos2d"),
                .product(name: "SDL", package: "Mangos2d"),
            ]
        ),
        .testTarget(
            name: "GameSharedTests",
            dependencies: ["GameShared"]
        ),
    ]
)
