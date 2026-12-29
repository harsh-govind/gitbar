// swift-tools-version:5.10
import PackageDescription

let package = Package(
    name: "GitBar",
    platforms: [.macOS(.v14)],
    targets: [
        .target(name: "GitCore"),
        .executableTarget(name: "GitBar", dependencies: ["GitCore"]),
        .executableTarget(name: "SelfTest", dependencies: ["GitCore"]),
        .executableTarget(name: "ReleaseTool", dependencies: ["GitCore"]),
    ]
)
