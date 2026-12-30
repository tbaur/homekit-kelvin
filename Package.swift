// swift-tools-version: 6.0
// Builds Core and its tests without HomeKit. The app itself is built from HomekitKelvin.xcodeproj.
import PackageDescription

let package = Package(
    name: "HomekitKelvinCore",
    platforms: [.macOS(.v14)],
    targets: [
        .target(name: "HomekitKelvinCore", path: "Core"),
        .testTarget(name: "HomekitKelvinCoreTests", dependencies: ["HomekitKelvinCore"], path: "Tests"),
    ]
)
