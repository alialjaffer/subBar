// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "Subbar",
    platforms: [.macOS(.v14)],
    products: [
        .executable(name: "Subbar", targets: ["Subbar"]),
        .executable(name: "SubbarWidget", targets: ["SubbarWidget"]),
        .executable(name: "subbar-statusline", targets: ["StatusLineHelper"]),
        .library(name: "SubbarUI", targets: ["SubbarCore", "SubbarDesign", "SubbarUI", "SubbarWidgetUI"]),
    ],
    targets: [
        .target(name: "SubbarCore"),
        .target(name: "SubbarDesign", dependencies: ["SubbarCore"]),
        .target(name: "SubbarUI", dependencies: ["SubbarCore", "SubbarDesign"]),
        .target(name: "SubbarWidgetUI", dependencies: ["SubbarCore", "SubbarDesign"]),
        .executableTarget(name: "Subbar", dependencies: ["SubbarCore", "SubbarUI"]),
        .executableTarget(
            name: "SubbarWidget",
            dependencies: ["SubbarWidgetUI"],
            linkerSettings: [.unsafeFlags(["-Xlinker", "-e", "-Xlinker", "_NSExtensionMain"])]),
        .executableTarget(name: "StatusLineHelper", dependencies: ["SubbarCore"]),
        .executableTarget(name: "MakeIcon"),
        .executableTarget(name: "CheckSheet", dependencies: ["SubbarCore"]),
        .testTarget(name: "SubbarCoreTests", dependencies: ["SubbarCore"]),
        .testTarget(name: "SubbarUITests", dependencies: ["SubbarUI"]),
    ]
)
