// swift-tools-version:6.0
import PackageDescription

let package = Package(
    name: "StrikethruCore",
    platforms: [
        .macOS(.v15),
        .iOS(.v18),
        .watchOS(.v11),
    ],
    products: [
        .library(
            name: "StrikethruCore",
            targets: ["StrikethruCore"]
        ),
    ],
    targets: [
        .target(
            name: "StrikethruCore",
            resources: [
                .process("Resources/Fonts"),
            ],
            swiftSettings: [
                .swiftLanguageMode(.v6),
            ]
        ),
        .testTarget(
            name: "StrikethruCoreTests",
            dependencies: ["StrikethruCore"],
            swiftSettings: [
                .swiftLanguageMode(.v6),
            ]
        ),
    ]
)
