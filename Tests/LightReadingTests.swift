// Copyright (c) 2026 tbaur
//
// Licensed under the Apache License, Version 2.0
// See LICENSE file for full license text

import Testing

@testable import HomekitKelvinCore

@Test func showsEverySetting() {
    let reading = LightReading(isOn: true, brightness: 80, mired: 357, hue: 28, saturation: 65)
    #expect(LightSetting.allCases.map(reading.text(for:)) == ["On", "80%", "357 mireds (2801K)", "28°", "65%"])
    #expect(LightReading(isOn: false).text(for: .power) == "Off")
}

@Test func hasNoTextForASettingWithoutAValue() {
    #expect(LightSetting.allCases.allSatisfy { LightReading().text(for: $0) == nil })
}

@Test(arguments: [0, -1])
func showsAnImpossibleMiredWithoutAKelvinValue(mired: Int) {
    #expect(LightReading(mired: mired).text(for: .colorTemperature) == "\(mired) mireds")
}
