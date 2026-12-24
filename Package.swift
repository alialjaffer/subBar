// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "Subbar",
    platforms: [.macOS(.v14)],
    products: [
        .executable(name: "Subbar", targets: ["Subbar"]),
        .executable(name: "subbar-statusline", targets: ["StatusLineHelper"]),
        .library(name: "SubbarUI", targets: ["SubbarCore", "SubbarUI"]),
    ],
    targets: [
        .target(name: "SubbarCore"),
        .target(name: "SubbarUI", dependencies: ["SubbarCore"]),
        .executableTarget(name: "Subbar", dependencies: ["SubbarCore", "SubbarUI"]),
        .executableTarget(name: "StatusLineHelper", dependencies: ["SubbarCore"]),
        .executableTarget(name: "MakeIcon"),
        .testTarget(name: "SubbarCoreTests", dependencies: ["SubbarCore"]),
    ]
)
