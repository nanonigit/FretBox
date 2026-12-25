// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "FretBox",
    platforms: [
        .macOS(.v15)
    ],
    products: [
        .library(name: "FretBoxCore", targets: ["FretBoxCore"]),
        .executable(name: "FretBox", targets: ["FretBox"])
    ],
    targets: [
        .target(
            name: "FretBoxCore",
            path: "Sources/FretBoxCore",
            resources: [
                .process("Resources")
            ]
        ),
        .executableTarget(
            name: "FretBox",
            dependencies: ["FretBoxCore"],
            path: "Sources/FretBox"
        ),
        .testTarget(
            name: "FretBoxTests",
            dependencies: ["FretBoxCore"],
            path: "Tests/FretBoxTests"
        )
    ]
)
