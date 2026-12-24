// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "Subbar",
    platforms: [.macOS(.v14)],
    products: [
        .executable(name: "Subbar", targets: ["Subbar"]),
        .executable(name: "SubbarWidget", targets: ["SubbarWidget"]),
        .executable(name: "subbar-statusline", targets: ["StatusLineHelper"]),
        .library(name: "SubbarUI", targets: ["SubbarCore", "SubbarState", "SubbarDesign", "SubbarUI", "SubbarWidgetUI"]),
    ],
    targets: [
        .target(name: "SubbarCore"),
        .target(name: "SubbarState", dependencies: ["SubbarCore"]),
        .target(name: "SubbarDesign", dependencies: ["SubbarCore", "SubbarState"]),
        .target(name: "SubbarUI", dependencies: ["SubbarCore", "SubbarState", "SubbarDesign"]),
        .target(name: "SubbarWidgetUI", dependencies: ["SubbarCore", "SubbarDesign"]),
        .executableTarget(name: "Subbar", dependencies: ["SubbarCore", "SubbarState", "SubbarUI"]),
        .executableTarget(
            name: "SubbarWidget",
            dependencies: ["SubbarWidgetUI"],
            linkerSettings: [.unsafeFlags(["-Xlinker", "-e", "-Xlinker", "_NSExtensionMain"])]),
        .executableTarget(name: "StatusLineHelper", dependencies: ["SubbarCore"]),
        .executableTarget(name: "MakeIcon"),
        .executableTarget(name: "CheckSheet", dependencies: ["SubbarCore"]),
        .testTarget(name: "SubbarCoreTests", dependencies: ["SubbarCore"]),
        .testTarget(name: "SubbarStateTests", dependencies: ["SubbarCore", "SubbarState"]),
        .testTarget(name: "SubbarUITests", dependencies: ["SubbarUI"]),
    ]
)
