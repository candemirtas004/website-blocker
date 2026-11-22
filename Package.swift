// swift-tools-version:5.9
import PackageDescription

let package = Package(
    name: "WebsiteBlocker",
    platforms: [.macOS(.v13)],
    targets: [
        .target(name: "BlockerCore"),
        .executableTarget(name: "blocker", dependencies: ["BlockerCore"]),
        .testTarget(name: "BlockerCoreTests", dependencies: ["BlockerCore"]),
    ]
)
