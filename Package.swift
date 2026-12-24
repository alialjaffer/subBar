// swift-tools-version: 6.0
import PackageDescription

#if os(Linux)
let products: [Product] = [
    .executable(name: "subbar-statusline", targets: ["StatusLineHelper"]),
    .library(name: "SubbarTray", targets: ["SubbarTray"]),
    .library(name: "GtkKit", targets: ["GtkKit"]),
    .executable(name: "GtkGallery", targets: ["GtkGallery"]),
    .executable(name: "subbar", targets: ["SubbarLinux"]),
    .executable(name: "linux-preview", targets: ["LinuxPreview"]),
    .executable(name: "subbar-statusline", targets: ["StatusLineHelper"])
]
let coreDependencies: [Target.Dependency] = ["CLibSecret"]
let platformTargets: [Target] = [
    .systemLibrary(
        name: "CLibSecret", pkgConfig: "libsecret-1",
        providers: [.apt(["libsecret-1-dev"]), .yum(["libsecret-devel"])]),
    .target(name: "SubbarLinuxServices", dependencies: ["SubbarCore"]),
    .testTarget(name: "SubbarLinuxServicesTests", dependencies: ["SubbarLinuxServices", "SubbarCore"]),
    .systemLibrary(
        name: "CGio", pkgConfig: "gio-unix-2.0",
        providers: [.apt(["libglib2.0-dev"]), .yum(["glib2-devel"])]),
    .target(name: "SubbarTray", dependencies: ["CGio"]),
    .testTarget(name: "SubbarTrayTests", dependencies: ["SubbarTray", "CGio"], resources: [.copy("FakeHost.py"), .copy("FakeWatcher.py")]),
    .target(name: "SubbarLinuxStyle", dependencies: ["SubbarCore"]),
    .testTarget(
        name: "SubbarLinuxStyleTests", dependencies: ["SubbarLinuxStyle", "SubbarCore"],
        exclude: ["csscheck.py", "render_sample.py"]),
    .systemLibrary(
        name: "CGtk", pkgConfig: "gtk4",
        providers: [.apt(["libgtk-4-dev"]), .yum(["gtk4-devel"])]),
    .target(name: "GtkKit", dependencies: ["CGtk"]),
    .executableTarget(name: "GtkGallery", dependencies: ["GtkKit"]),
    .testTarget(name: "GtkKitTests", dependencies: ["GtkKit"]),
    .systemLibrary(
        name: "CFontconfig", pkgConfig: "fontconfig",
        providers: [.apt(["libfontconfig-dev"]), .yum(["fontconfig-devel"])]),
    .target(
        name: "SubbarLinuxUI",
        dependencies: ["CGtk", "CFontconfig", "GtkKit", "SubbarCore", "SubbarState", "SubbarLinuxStyle", "SubbarLinuxServices", "SubbarTray"]),
    .executableTarget(name: "SubbarLinux", dependencies: ["SubbarLinuxUI", "GtkKit", "SubbarLinuxServices"]),
    .testTarget(
        name: "SubbarLinuxUITests",
        dependencies: ["SubbarLinuxUI", "SubbarCore", "SubbarState", "SubbarLinuxStyle"]),
    .executableTarget(
        name: "LinuxPreview",
        dependencies: ["SubbarLinuxUI", "GtkKit", "SubbarCore", "SubbarLinuxServices", "SubbarLinuxStyle", "SubbarState"])
]
#else
let products: [Product] = [
    .executable(name: "Subbar", targets: ["Subbar"]),
    .executable(name: "SubbarWidget", targets: ["SubbarWidget"]),
    .executable(name: "subbar-statusline", targets: ["StatusLineHelper"]),
    .library(name: "SubbarUI", targets: ["SubbarCore", "SubbarState", "SubbarDesign", "SubbarUI", "SubbarWidgetUI"]),
]
let coreDependencies: [Target.Dependency] = []
let platformTargets: [Target] = [
    .target(name: "SubbarDesign", dependencies: ["SubbarCore", "SubbarState"]),
    .target(name: "SubbarUI", dependencies: ["SubbarCore", "SubbarState", "SubbarDesign"]),
    .target(name: "SubbarWidgetUI", dependencies: ["SubbarCore", "SubbarDesign"]),
    .executableTarget(name: "Subbar", dependencies: ["SubbarCore", "SubbarState", "SubbarUI"]),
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
        .target(name: "SubbarState", dependencies: ["SubbarCore"]),
        .executableTarget(name: "StatusLineHelper", dependencies: ["SubbarCore"]),
        .executableTarget(name: "CheckSheet", dependencies: ["SubbarCore"]),
        .testTarget(name: "SubbarCoreTests", dependencies: ["SubbarCore"]),
        .testTarget(name: "SubbarStateTests", dependencies: ["SubbarCore", "SubbarState"]),
    ]
)
