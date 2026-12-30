// Copyright (c) 2026 tbaur
//
// Licensed under the Apache License, Version 2.0
// See LICENSE file for full license text

import Foundation

/// The brightness field. It shows the light's own brightness until the user types, and then keeps what they typed.
struct BrightnessEntry: Equatable, Sendable {
    /// The brightness that the light reported, in percent.
    var reported: Int?
    private var typed: String?

    var text: String {
        if let typed { return typed }
        guard let reported, Self.range.contains(reported) else { return "" }
        return String(reported)
    }

    private static let range = 1...100

    mutating func edit(_ newText: String) {
        // A text field can send its old text again when it gains focus. That is not an edit.
        guard newText != text else { return }
        typed = newText
    }

    /// The brightness to set, or nil to leave it as it is. 0 is refused, because it would turn the light off.
    func target() throws -> Int? {
        var number = text.trimmingCharacters(in: .whitespaces)
        if number.isEmpty { return nil }
        if number.hasSuffix("%") { number = number.dropLast().trimmingCharacters(in: .whitespaces) }
        guard let percent = Int(number), Self.range.contains(percent) else {
            throw ColorTemperatureError.invalidBrightness
        }
        return percent
    }
}
