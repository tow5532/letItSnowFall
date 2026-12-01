// swift-tools-version:5.9
import PackageDescription

let package = Package(
    name: "LetItSnowMac",
    platforms: [.macOS(.v13)],
    targets: [
        .target(name: "SnowCore"),
        .executableTarget(name: "LetItSnowMac", dependencies: ["SnowCore"]),
        .testTarget(name: "SnowCoreTests", dependencies: ["SnowCore"]),
        .testTarget(name: "LetItSnowMacTests", dependencies: ["LetItSnowMac"]),
    ]
)
