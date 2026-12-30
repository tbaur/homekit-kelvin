// Copyright (c) 2026 tbaur
//
// Licensed under the Apache License, Version 2.0
// See LICENSE file for full license text

import Foundation

/// A setting that a light can have, in the order that the app reads and shows them.
enum LightSetting: String, CaseIterable, Sendable {
    case power = "Power"
    case brightness = "Brightness"
    case colorTemperature = "Color temperature"
    case hue = "Hue"
    case saturation = "Saturation"
}

/// A light that has a color temperature setting.
struct Light: Identifiable {
    let id: UUID
    let name: String
    let room: String?
    let home: String
    /// The color temperatures that the light accepts, or nil if it reported a range that makes no sense.
    let range: MiredRange?
    let settings: Set<LightSetting>
    let device: any LightDevice

    /// The name to show for a light. An accessory with several lights in it needs the name of each one too.
    static func name(accessory: String, service: String, isOnlyLight: Bool) -> String {
        if isOnlyLight || service.isEmpty { return accessory }
        return service.localizedCaseInsensitiveContains(accessory) ? service : "\(accessory) \(service)"
    }

    /// Asks the light for its settings. A setting that can't be read is nil in the result, and the others still count.
    /// Throws only if none of them can be read.
    @MainActor
    func read() async throws -> LightReading {
        var values: [LightSetting: Int] = [:]
        var firstError: (any Error)?
        for setting in LightSetting.allCases where settings.contains(setting) {
            do {
                values[setting] = try await device.read(setting)
            } catch {
                firstError = firstError ?? error
            }
        }
        if let firstError, values.isEmpty { throw firstError }
        return LightReading(
            isOn: values[.power].map { $0 != 0 },
            brightness: values[.brightness],
            mired: values[.colorTemperature],
            hue: values[.hue],
            saturation: values[.saturation]
        )
    }
}
