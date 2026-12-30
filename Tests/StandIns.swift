// Copyright (c) 2026 tbaur
//
// Licensed under the Apache License, Version 2.0
// See LICENSE file for full license text

import Foundation

@testable import HomekitKelvinCore

struct StandInError: Error, Equatable, LocalizedError {
    let errorDescription: String?

    init(_ description: String) { errorDescription = description }
}

/// A home that the test fills in and changes.
@MainActor
final class StandInSource: LightSource {
    var isDenied = false
    var lights: [Light]?
    var onChange: (() -> Void)?

    init(_ lights: [Light]? = nil) { self.lights = lights }

    func change(to lights: [Light]?) {
        self.lights = lights
        onChange?()
    }
}

/// A light that records what it is asked to do.
@MainActor
final class StandInDevice: LightDevice {
    enum Call: Equatable {
        case write(LightSetting, Int)
        case addScene(String)
        case addToScene(LightSetting, Int)
        case removeScene
    }

    var values: [LightSetting: Int]
    var sceneNames: [String] = []
    private(set) var calls: [Call] = []

    var readErrors: [LightSetting: StandInError] = [:]
    var writeErrors: [LightSetting: StandInError] = [:]
    var sceneErrors: [LightSetting: StandInError] = [:]
    var removeError: StandInError?
    /// Changes what the light stores when a value is written, as a light that rounds does.
    var stored: (LightSetting, Int) -> Int = { $1 }
    /// Runs before each read is answered, so that a test can do something in the middle of it.
    var beforeRead: (LightSetting) async -> Void = { _ in }

    init(_ values: [LightSetting: Int]) { self.values = values }

    func read(_ setting: LightSetting) async throws -> Int? {
        await beforeRead(setting)
        if let error = readErrors[setting] { throw error }
        return values[setting]
    }

    func write(_ value: Int, to setting: LightSetting) async throws {
        if let error = writeErrors[setting] { throw error }
        calls.append(.write(setting, value))
        values[setting] = stored(setting, value)
    }

    func addScene(named name: String) async throws -> any LightScene {
        calls.append(.addScene(name))
        return Scene(device: self)
    }

    private struct Scene: LightScene {
        let device: StandInDevice

        func add(_ value: Int, for setting: LightSetting) async throws {
            if let error = device.sceneErrors[setting] { throw error }
            device.calls.append(.addToScene(setting, value))
        }

        func remove() async throws {
            if let error = device.removeError { throw error }
            device.calls.append(.removeScene)
        }
    }
}

extension Light {
    @MainActor
    static func standIn(
        _ device: StandInDevice, name: String = "Desk Lamp", room: String? = "Zone One", home: String = "Home",
        range: MiredRange? = try? MiredRange(minimum: 153, maximum: 500, step: 1)
    ) -> Light {
        Light(
            id: UUID(), name: name, room: room, home: home, range: range, settings: Set(device.values.keys),
            device: device)
    }
}
