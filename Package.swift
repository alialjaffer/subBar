// swift-tools-version: 6.0
import PackageDescription

#if os(Linux)
let products: [Product] = [
    .executable(name: "subbar", targets: ["SubbarLinux"]),
    .executable(name: "subbar-statusline", targets: ["StatusLineHelper"]),
    .executable(name: "linux-preview", targets: ["LinuxPreview"]),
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
        exclude: ["csscheck.py", "render_sample.py", "render_sample.sh"]),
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
    .executableTarget(name: "SubbarLinux", dependencies: ["SubbarLinuxUI", "GtkKit", "SubbarLinuxServices", "SubbarCore", "SubbarState"]),
    .testTarget(
        name: "SubbarLinuxUITests",
        dependencies: ["SubbarLinuxUI", "CGtk", "GtkKit", "SubbarCore", "SubbarState", "SubbarLinuxServices", "SubbarLinuxStyle"],
        exclude: ["run_tray_menu_clicks.sh", "tray_menu_clicks.py"],
        resources: [.copy("FakeNotifications.py")]),
    .executableTarget(
        name: "LinuxPreview",
        dependencies: ["SubbarLinuxUI", "GtkKit", "SubbarCore", "SubbarLinuxServices", "SubbarLinuxStyle", "SubbarState"]),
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
    platforms: [.macOS("26.0")],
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
