// Copyright (c) 2026 tbaur
//
// Licensed under the Apache License, Version 2.0
// See LICENSE file for full license text

import Testing

@testable import HomekitKelvinCore

@Test func startsWithBothUnitsFilledIn() throws {
    let entry = TemperatureEntry(kelvin: 2800)
    #expect(entry.kelvinText == "2800")
    #expect(entry.miredText == "357")
    #expect(try entry.target() == .kelvin(2800))
}

@Test func typingInOneFieldFillsInTheOther() throws {
    var entry = TemperatureEntry(kelvin: 2800)
    entry.editMired("250")
    #expect(entry.kelvinText == "4000")
    #expect(try entry.target() == .mired(250))
    entry.editKelvin("2700")
    #expect(entry.miredText == "370")
    #expect(try entry.target() == .kelvin(2700))
}

@Test func focusingAFieldDoesNotChangeTheOther() throws {
    var entry = TemperatureEntry(kelvin: 2800)
    entry.editMired("357")
    #expect(entry.kelvinText == "2800")
    #expect(try entry.target() == .kelvin(2800))
}

@Test(arguments: ["", "abc", "2,800", "2800.5", "-5", "0", "99999999999999999999"])
func refusesTextThatIsNotAWholeNumber(text: String) {
    var entry = TemperatureEntry(kelvin: 2800)
    entry.editKelvin(text)
    #expect(entry.miredText == "")
    #expect(throws: ColorTemperatureError.notANumber) { try entry.target() }
    entry.editMired("357")
    entry.editMired(text)
    #expect(entry.kelvinText == "")
    #expect(throws: ColorTemperatureError.notANumber) { try entry.target() }
}

@Test func namesTheSceneAfterWhatWasTyped() {
    var entry = TemperatureEntry(kelvin: 2800)
    #expect(entry.suggestedSceneName(for: "Desk Lamp") == "Desk Lamp 2800K")
    #expect(entry.suggestedSceneName(for: nil) == "2800K")
    entry.editMired("345")
    #expect(entry.suggestedSceneName(for: "Desk Lamp") == "Desk Lamp 345 mired")
    entry.editMired("")
    #expect(entry.suggestedSceneName(for: "Desk Lamp") == "Desk Lamp")
}

@Test func usesATypedMiredExactlyAndChecksTheRange() throws {
    let range = try MiredRange(minimum: 153, maximum: 500, step: 1)
    #expect(try range.mired(for: .mired(358)) == 358)
    #expect(try range.mired(for: .mired(153)) == 153)
    #expect(try range.mired(for: .mired(500)) == 500)
    #expect(try range.mired(for: .kelvin(2800)) == 357)
    #expect(throws: ColorTemperatureError.miredOutOfRange(mired: 501, minimum: 153, maximum: 500)) {
        try range.mired(for: .mired(501))
    }
}

@Test(arguments: [
    ("Desk Lamp (Left)", "Desk Lamp Left 2800K"), ("_Lamp", "Lamp 2800K"), ("Hall-Light  2", "Hall Light 2 2800K"),
    ("Zone One's Lamp", "Zone One's Lamp 2800K"), ("Zone One\u{2019}s Lamp", "Zone One's Lamp 2800K"),
    ("'Lamp'", "Lamp 2800K"), ("L\u{E4}mpchen", "L\u{E4}mpchen 2800K"), ("()", "2800K"), ("", "2800K"),
])
func suggestsOnlyNamesThatHomeKitAccepts(lightName: String, expected: String) {
    #expect(TemperatureEntry(kelvin: 2800).suggestedSceneName(for: lightName) == expected)
}
