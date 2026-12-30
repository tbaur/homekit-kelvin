// Copyright (c) 2026 tbaur
//
// Licensed under the Apache License, Version 2.0
// See LICENSE file for full license text

import Foundation

enum ColorTemperatureError: Error, Equatable, LocalizedError {
    case notANumber
    case invalidBrightness
    case invalidKelvin(Int)
    case invalidRange
    case outOfRange(kelvin: Int, coolest: Int, warmest: Int)
    case miredOutOfRange(mired: Int, minimum: Int, maximum: Int)

    var errorDescription: String? {
        switch self {
        case .notANumber:
            "Enter a whole number above 0, without commas."
        case .invalidBrightness:
            "Enter a brightness from 1 to 100, or clear the field to leave it alone."
        case .invalidKelvin(let kelvin):
            "\(kelvin)K is not a valid color temperature."
        case .invalidRange:
            "The light reported a color temperature range that makes no sense."
        case .outOfRange(let kelvin, let coolest, let warmest):
            "This light can't show \(kelvin)K. It can do \(warmest)K to \(coolest)K."
        case .miredOutOfRange(let mired, let minimum, let maximum):
            "This light can't show \(mired) mireds. It can do \(minimum) to \(maximum) mireds."
        }
    }
}

/// The color temperatures that a light accepts, in mireds (1,000,000 / kelvin).
struct MiredRange: Equatable, Sendable {
    let minimum: Int
    let maximum: Int
    let step: Int

    /// Missing values fall back to the HomeKit defaults of 50 to 400 mireds in steps of 1.
    init(minimum: Int?, maximum: Int?, step: Int?) throws {
        let low = minimum ?? 50
        let high = maximum ?? 400
        let increment = step ?? 1
        guard low > 0, high >= low, increment > 0 else { throw ColorTemperatureError.invalidRange }
        self.minimum = low
        self.maximum = high
        self.step = increment
    }

    /// The value the light accepts that is closest to `target`.
    func mired(for target: TemperatureTarget) throws -> Int {
        switch target {
        case .kelvin(let kelvin):
            return try mired(forKelvin: kelvin)
        case .mired(let mired):
            guard mired >= minimum, mired <= maximum else {
                throw ColorTemperatureError.miredOutOfRange(mired: mired, minimum: minimum, maximum: maximum)
            }
            return snapped(Double(mired))
        }
    }

    /// The value the light accepts that is closest to `kelvin`.
    func mired(forKelvin kelvin: Int) throws -> Int {
        guard kelvin > 0 else { throw ColorTemperatureError.invalidKelvin(kelvin) }
        let wanted = 1_000_000 / Double(kelvin)
        guard wanted.rounded() >= Double(minimum), wanted.rounded() <= Double(maximum) else {
            throw ColorTemperatureError.outOfRange(
                kelvin: kelvin,
                coolest: Self.kelvin(forMired: minimum),
                warmest: Self.kelvin(forMired: maximum)
            )
        }
        return snapped(wanted)
    }

    private func snapped(_ wanted: Double) -> Int {
        let steps = ((wanted - Double(minimum)) / Double(step)).rounded()
        let nearest = minimum + Int(steps) * step
        return nearest > maximum ? nearest - step : nearest
    }

    /// Both units, such as "357 mireds (2801K)". A light can report 0, which has no kelvin value.
    static func label(forMired mired: Int) -> String {
        mired > 0 ? "\(mired) mireds (\(kelvin(forMired: mired))K)" : "\(mired) mireds"
    }

    static func kelvin(forMired mired: Int) -> Int {
        Int((1_000_000 / Double(mired)).rounded())
    }
}
