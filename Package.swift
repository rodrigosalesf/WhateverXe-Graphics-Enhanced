// swift-tools-version: 5.10
import PackageDescription

let package = Package(
    name: "WhateverXeGraphicsEnhanced",
    platforms: [.macOS("15.0")],
    products: [
        .library(name: "GraphicsEnhanced", targets: ["GraphicsEnhanced"]),
        .executable(name: "wxge-probe", targets: ["Probe"]),
        .executable(name: "WhateverXeGraphicsEnhanced", targets: ["App"])
    ],
    targets: [
        .target(name: "WXCore", path: "core", publicHeadersPath: "include"),
        .target(name: "NativeMedia", path: "framework/NativeMedia", publicHeadersPath: "include",
                linkerSettings: [
                    .linkedFramework("CoreMedia"), .linkedFramework("CoreVideo"),
                    .linkedFramework("VideoToolbox"), .linkedFramework("CoreFoundation"), .linkedFramework("IOKit")
                ]),
        .target(name: "GraphicsEnhanced", dependencies: ["WXCore", "NativeMedia"], path: "framework/Sources"),
        .executableTarget(name: "Probe", dependencies: ["GraphicsEnhanced"], path: "daemon"),
        .executableTarget(name: "App", dependencies: ["GraphicsEnhanced"], path: "app", exclude: ["Info.plist"]),
        .testTarget(name: "GraphicsEnhancedTests", dependencies: ["GraphicsEnhanced"], path: "tests/native")
    ],
    cxxLanguageStandard: .cxx17
)
