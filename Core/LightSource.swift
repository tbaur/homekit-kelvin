// Copyright (c) 2026 tbaur
//
// Licensed under the Apache License, Version 2.0
// See LICENSE file for full license text

/// Where the lights come from. The app uses HomeKit. The tests and the demo use stand-ins, so they need no home.
@MainActor
protocol LightSource: AnyObject {
    /// Whether the user or the system refuses the app access to the home.
    var isDenied: Bool { get }
    /// Nil until the home has loaded.
    var lights: [Light]? { get }
    /// Called after `isDenied` or `lights` changes.
    var onChange: (() -> Void)? { get set }
}

/// The calls that reach one light, and the home that it is in.
@MainActor
protocol LightDevice {
    /// Asks the light itself, not a cache. Nil if the light answers without a usable value.
    func read(_ setting: LightSetting) async throws -> Int?
    /// Power is 1 for on and 0 for off.
    func write(_ value: Int, to setting: LightSetting) async throws
    /// The names of all scenes in the light's home.
    var sceneNames: [String] { get }
    /// Adds a scene that does nothing yet.
    func addScene(named name: String) async throws -> any LightScene
}

/// A scene that the app is building.
@MainActor
protocol LightScene {
    func add(_ value: Int, for setting: LightSetting) async throws
    func remove() async throws
}
