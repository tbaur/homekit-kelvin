// Copyright (c) 2026 tbaur
//
// Licensed under the Apache License, Version 2.0
// See LICENSE file for full license text

import Testing

@testable import HomekitKelvinCore

@Test func startsAtTheBrightnessTheLightReports() throws {
    var entry = BrightnessEntry()
    #expect(entry.text == "")
    #expect(try entry.target() == nil)
    entry.reported = 80
    #expect(entry.text == "80")
    #expect(try entry.target() == 80)
}

@Test func keepsWhatTheUserTyped() throws {
    var entry = BrightnessEntry(reported: 80)
    entry.edit("45")
    entry.reported = 20
    #expect(entry.text == "45")
    #expect(try entry.target() == 45)
}

@Test func anEmptyFieldLeavesTheBrightnessAlone() throws {
    var entry = BrightnessEntry(reported: 80)
    entry.edit("")
    #expect(try entry.target() == nil)
    entry.edit("  ")
    #expect(try entry.target() == nil)
}

@Test func focusingTheBrightnessFieldIsNotAnEdit() {
    var entry = BrightnessEntry(reported: 80)
    entry.edit("80")
    entry.reported = 20
    #expect(entry.text == "20")
}

@Test(arguments: [("1", 1), ("100", 100), (" 45 ", 45), ("45%", 45), ("45 %", 45)])
func acceptsAPercentage(text: String, expected: Int) throws {
    var entry = BrightnessEntry()
    entry.edit(text)
    #expect(try entry.target() == expected)
}

@Test(arguments: ["0", "101", "-5", "45.5", "abc", "%", "99999999999999999999"])
func refusesABrightnessThatIsNotOneToAHundred(text: String) {
    var entry = BrightnessEntry(reported: 80)
    entry.edit(text)
    #expect(throws: ColorTemperatureError.invalidBrightness) { try entry.target() }
}

@Test(arguments: [0, -1, 101])
func doesNotSuggestABrightnessThatCannotBeSet(reported: Int) throws {
    #expect(try BrightnessEntry(reported: reported).target() == nil)
}

@Test func describesWhatTheLightWillGet() {
    #expect(LightSettings(mired: 370, brightness: 60).label == "370 mireds (2703K), 60% brightness")
    #expect(LightSettings(mired: 370, brightness: nil).label == "370 mireds (2703K)")
}
