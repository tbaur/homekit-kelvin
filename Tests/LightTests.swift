// Copyright (c) 2026 tbaur
//
// Licensed under the Apache License, Version 2.0
// See LICENSE file for full license text

import Testing

@testable import HomekitKelvinCore

@Test func namesALightAfterItsAccessory() {
    #expect(Light.name(accessory: "Desk Lamp", service: "Light 1", isOnlyLight: true) == "Desk Lamp")
}

@Test func tellsTheLightsOfOneAccessoryApart() {
    #expect(Light.name(accessory: "Ceiling Fan", service: "Left", isOnlyLight: false) == "Ceiling Fan Left")
    #expect(Light.name(accessory: "Ceiling Fan", service: "Ceiling fan 2", isOnlyLight: false) == "Ceiling fan 2")
    #expect(Light.name(accessory: "Ceiling Fan", service: "", isOnlyLight: false) == "Ceiling Fan")
}

@MainActor
@Test func readsOnlyTheSettingsTheLightHas() async throws {
    let device = StandInDevice([.power: 1, .colorTemperature: 357])
    device.readErrors[.hue] = StandInError("This light has no hue.")
    #expect(try await Light.standIn(device).read() == LightReading(isOn: true, mired: 357))
}

@MainActor
@Test func keepsTheOtherSettingsWhenSomeCannotBeRead() async throws {
    let device = StandInDevice([.power: 0, .colorTemperature: 357, .hue: 28])
    let light = Light.standIn(device)
    device.readErrors[.colorTemperature] = StandInError("No answer.")
    device.values[.hue] = nil
    #expect(try await light.read() == LightReading(isOn: false))
}

@MainActor
@Test func failsWithTheFirstErrorWhenNothingCanBeRead() async {
    let device = StandInDevice([.power: 1, .colorTemperature: 357])
    device.readErrors = [.power: StandInError("First."), .colorTemperature: StandInError("Second.")]
    await #expect(throws: StandInError("First.")) { try await Light.standIn(device).read() }
}
