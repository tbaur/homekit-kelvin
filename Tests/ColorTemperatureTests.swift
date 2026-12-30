// Copyright (c) 2026 tbaur
//
// Licensed under the Apache License, Version 2.0
// See LICENSE file for full license text

import Testing

@testable import HomekitKelvinCore

@Test func picks357MiredsFor2800K() throws {
    let range = try MiredRange(minimum: 153, maximum: 500, step: 1)
    #expect(try range.mired(forKelvin: 2800) == 357)
    #expect(MiredRange.kelvin(forMired: 357) == 2801)
}

@Test func usesHomeKitDefaultsWhenTheLightReportsNoRange() throws {
    let range = try MiredRange(minimum: nil, maximum: nil, step: nil)
    #expect(range == (try MiredRange(minimum: 50, maximum: 400, step: 1)))
    #expect(try range.mired(forKelvin: 2800) == 357)
}

@Test func snapsToTheStepAndStaysInRange() throws {
    #expect(try MiredRange(minimum: 150, maximum: 400, step: 10).mired(forKelvin: 2800) == 360)
    #expect(try MiredRange(minimum: 150, maximum: 357, step: 10).mired(forKelvin: 2800) == 350)
}

@Test func acceptsTheEndsOfTheRange() throws {
    #expect(try MiredRange(minimum: 357, maximum: 400, step: 1).mired(forKelvin: 2800) == 357)
    #expect(try MiredRange(minimum: 153, maximum: 357, step: 1).mired(forKelvin: 2800) == 357)
}

@Test func refusesAValueOutsideTheRange() throws {
    let range = try MiredRange(minimum: 153, maximum: 333, step: 1)
    #expect(throws: ColorTemperatureError.outOfRange(kelvin: 2800, coolest: 6536, warmest: 3003)) {
        try range.mired(forKelvin: 2800)
    }
}

@Test func refusesBadInput() throws {
    let range = try MiredRange(minimum: 153, maximum: 500, step: 1)
    #expect(throws: ColorTemperatureError.invalidKelvin(0)) { try range.mired(forKelvin: 0) }
    #expect(throws: ColorTemperatureError.invalidRange) { try MiredRange(minimum: 400, maximum: 50, step: 1) }
    #expect(throws: ColorTemperatureError.invalidRange) { try MiredRange(minimum: 50, maximum: 400, step: 0) }
}

@Test func everyMiredSurvivesTheTripThroughKelvin() throws {
    let range = try MiredRange(minimum: 50, maximum: 700, step: 1)
    for mired in range.minimum...range.maximum {
        #expect(try range.mired(forKelvin: MiredRange.kelvin(forMired: mired)) == mired)
    }
}
