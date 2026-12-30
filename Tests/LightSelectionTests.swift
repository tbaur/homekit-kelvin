// Copyright (c) 2026 tbaur
//
// Licensed under the Apache License, Version 2.0
// See LICENSE file for full license text

import Foundation
import Testing

@testable import HomekitKelvinCore

private let one = UUID()
private let two = UUID()

@Test func selectsTheLightChosenLastTime() {
    #expect(LightSelection.initial(remembered: two, available: [one, two]) == two)
}

@Test func selectsTheOnlyLight() {
    #expect(LightSelection.initial(remembered: nil, available: [one]) == one)
    #expect(LightSelection.initial(remembered: two, available: [one]) == one)
}

@Test func selectsNothingWhenTheChoiceIsOpen() {
    #expect(LightSelection.initial(remembered: nil, available: [one, two]) == nil)
    #expect(LightSelection.initial(remembered: UUID(), available: [one, two]) == nil)
    #expect(LightSelection.initial(remembered: one, available: []) == nil)
}
