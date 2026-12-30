// Copyright (c) 2026 tbaur
//
// Licensed under the Apache License, Version 2.0
// See LICENSE file for full license text

/// What the app sends to a light or saves in a scene. A nil brightness leaves the light's brightness as it is.
struct LightSettings: Equatable, Sendable {
    let mired: Int
    let brightness: Int?

    var label: String {
        let color = MiredRange.label(forMired: mired)
        return brightness.map { "\(color), \($0)% brightness" } ?? color
    }
}
