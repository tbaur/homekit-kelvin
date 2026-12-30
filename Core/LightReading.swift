// Copyright (c) 2026 tbaur
//
// Licensed under the Apache License, Version 2.0
// See LICENSE file for full license text

/// What a light says it is set to. A value is nil when the light doesn't have that setting, or it couldn't be read.
struct LightReading: Equatable, Sendable {
    var isOn: Bool?
    var brightness: Int?
    var mired: Int?
    var hue: Int?
    var saturation: Int?

    /// The value of one setting, ready to show.
    func text(for setting: LightSetting) -> String? {
        switch setting {
        case .power: isOn.map { $0 ? "On" : "Off" }
        case .brightness: brightness.map { "\($0)%" }
        case .colorTemperature: mired.map(MiredRange.label(forMired:))
        case .hue: hue.map { "\($0)°" }
        case .saturation: saturation.map { "\($0)%" }
        }
    }
}
