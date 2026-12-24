// swift-tools-version: 6.0
import PackageDescription

#if os(Linux)
let products: [Product] = [
    .library(name: "GtkKit", targets: ["GtkKit"]),
    .executable(name: "GtkGallery", targets: ["GtkGallery"]),
    .executable(name: "subbar-statusline", targets: ["StatusLineHelper"])
]
let coreDependencies: [Target.Dependency] = ["CLibSecret"]
let platformTargets: [Target] = [
    .systemLibrary(
        name: "CLibSecret", pkgConfig: "libsecret-1",
        providers: [.apt(["libsecret-1-dev"]), .yum(["libsecret-devel"])]),
    .systemLibrary(
        name: "CGtk", pkgConfig: "gtk4",
        providers: [.apt(["libgtk-4-dev"]), .yum(["gtk4-devel"])]),
    .target(name: "GtkKit", dependencies: ["CGtk"]),
    .executableTarget(name: "GtkGallery", dependencies: ["GtkKit"]),
    .testTarget(name: "GtkKitTests", dependencies: ["GtkKit"])
]
#else
let products: [Product] = [
    .executable(name: "Subbar", targets: ["Subbar"]),
    .executable(name: "SubbarWidget", targets: ["SubbarWidget"]),
    .executable(name: "subbar-statusline", targets: ["StatusLineHelper"]),
    .library(name: "SubbarUI", targets: ["SubbarCore", "SubbarDesign", "SubbarUI", "SubbarWidgetUI"]),
]
let coreDependencies: [Target.Dependency] = []
let platformTargets: [Target] = [
    .target(name: "SubbarDesign", dependencies: ["SubbarCore"]),
    .target(name: "SubbarUI", dependencies: ["SubbarCore", "SubbarDesign"]),
    .target(name: "SubbarWidgetUI", dependencies: ["SubbarCore", "SubbarDesign"]),
    .executableTarget(name: "Subbar", dependencies: ["SubbarCore", "SubbarUI"]),
    .executableTarget(
        name: "SubbarWidget",
        dependencies: ["SubbarWidgetUI"],
        linkerSettings: [.unsafeFlags(["-Xlinker", "-e", "-Xlinker", "_NSExtensionMain"])]),
    .executableTarget(name: "MakeIcon"),
    .testTarget(name: "SubbarUITests", dependencies: ["SubbarUI"]),
]
#endif

let package = Package(
    name: "Subbar",
    platforms: [.macOS(.v14)],
    products: products,
    targets: platformTargets + [
        .target(name: "SubbarCore", dependencies: coreDependencies),
        .executableTarget(name: "StatusLineHelper", dependencies: ["SubbarCore"]),
        .executableTarget(name: "CheckSheet", dependencies: ["SubbarCore"]),
        .testTarget(name: "SubbarCoreTests", dependencies: ["SubbarCore"]),
    ]
)
