// swift-tools-version: 6.0
//
// Copyright (c) 2026 tbaur
//
// Licensed under the Apache License, Version 2.0
// See LICENSE file for full license text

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
