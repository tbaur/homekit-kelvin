// Copyright (c) 2026 tbaur
//
// Licensed under the Apache License, Version 2.0
// See LICENSE file for full license text

import Foundation

/// The color temperature that the user typed, in the unit they typed it in.
enum TemperatureTarget: Equatable, Sendable {
    case kelvin(Int)
    case mired(Int)
}

/// Two linked text fields. An edit to one fills in the nearest whole value in the other.
struct TemperatureEntry: Equatable, Sendable {
    private enum Unit { case kelvin, mired }

    private(set) var kelvinText: String
    private(set) var miredText: String
    private var editedUnit = Unit.kelvin

    init(kelvin: Int) {
        kelvinText = String(kelvin)
        miredText = Self.converted(String(kelvin))
    }

    mutating func editKelvin(_ text: String) {
        // A text field can send its old text again when it gains focus. That is not an edit.
        guard text != kelvinText else { return }
        kelvinText = text
        miredText = Self.converted(text)
        editedUnit = .kelvin
    }

    mutating func editMired(_ text: String) {
        guard text != miredText else { return }
        miredText = text
        kelvinText = Self.converted(text)
        editedUnit = .mired
    }

    func target() throws -> TemperatureTarget {
        switch editedUnit {
        case .kelvin:
            guard let kelvin = Self.number(kelvinText) else { throw ColorTemperatureError.notANumber }
            return .kelvin(kelvin)
        case .mired:
            guard let mired = Self.number(miredText) else { throw ColorTemperatureError.notANumber }
            return .mired(mired)
        }
    }

    /// A scene name from the light and what was typed, such as "Desk Lamp 2800K" or "Desk Lamp 357 mired".
    func suggestedSceneName(for lightName: String?) -> String {
        let number: String? =
            switch try? target() {
            case .kelvin(let kelvin): "\(kelvin)K"
            case .mired(let mired): "\(mired) mired"
            case nil: nil
            }
        return [lightName.map(Self.allowedInSceneName), number].compactMap(\.self).filter { !$0.isEmpty }
            .joined(separator: " ")
    }

    /// HomeKit refuses a scene name that has other characters than letters, digits, spaces and apostrophes, or that
    /// starts or ends with an apostrophe. The name of a light from a bridge can have any character.
    private static func allowedInSceneName(_ name: String) -> String {
        name.replacingOccurrences(of: "\u{2019}", with: "'")
            .split { !($0.isLetter || $0.isNumber || $0 == "'") }
            .joined(separator: " ")
            .trimmingCharacters(in: CharacterSet(charactersIn: "' "))
    }

    private static func number(_ text: String) -> Int? {
        guard let value = Int(text.trimmingCharacters(in: .whitespaces)), value > 0 else { return nil }
        return value
    }

    /// Kelvin to mired and mired to kelvin are the same sum: 1,000,000 / value.
    private static func converted(_ text: String) -> String {
        guard let value = number(text) else { return "" }
        let result = MiredRange.kelvin(forMired: value)
        return result > 0 ? String(result) : ""
    }
}
