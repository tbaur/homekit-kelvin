// Copyright (c) 2026 tbaur
//
// Licensed under the Apache License, Version 2.0
// See LICENSE file for full license text

#if DEBUG
    import Foundation

    /// A made-up home, for `make demo` and for previews. It needs no home, no signing and no permission.
    @MainActor
    final class SampleHome: LightSource {
        let isDenied = false
        let lights: [Light]?
        var onChange: (() -> Void)?

        init() {
            let scenes = Scenes()
            func light(
                _ name: String, _ room: String, _ range: ClosedRange<Int>, _ values: [LightSetting: Int]
            ) -> Light {
                Light(
                    id: UUID(),
                    name: name,
                    room: room,
                    home: "Sample Home",
                    range: try? MiredRange(minimum: range.lowerBound, maximum: range.upperBound, step: 1),
                    settings: Set(values.keys),
                    device: SampleLight(values: values, scenes: scenes)
                )
            }
            lights = [
                light(
                    "Desk Lamp", "Zone One", 153...500,
                    [.power: 1, .brightness: 80, .colorTemperature: 250, .hue: 28, .saturation: 34]),
                light("Ceiling Light", "Zone Two", 153...454, [.power: 0, .brightness: 40, .colorTemperature: 370]),
                light("Cabinet Light", "Zone Two", 200...370, [.power: 1, .colorTemperature: 333]),
            ]
        }
    }

    @MainActor
    private final class Scenes {
        var names = ["Desk Lamp 4000K"]
    }

    @MainActor
    private final class SampleLight: LightDevice {
        private var values: [LightSetting: Int]
        private let scenes: Scenes

        init(values: [LightSetting: Int], scenes: Scenes) {
            self.values = values
            self.scenes = scenes
        }

        var sceneNames: [String] { scenes.names }

        func read(_ setting: LightSetting) async throws -> Int? {
            // About as long as a real light takes to answer.
            try await Task.sleep(for: .milliseconds(80))
            return values[setting]
        }

        func write(_ value: Int, to setting: LightSetting) async throws {
            try await Task.sleep(for: .milliseconds(80))
            values[setting] = value
        }

        func addScene(named name: String) async throws -> any LightScene {
            scenes.names.append(name)
            return SampleScene(name: name, scenes: scenes)
        }
    }

    private struct SampleScene: LightScene {
        let name: String
        let scenes: Scenes

        func add(_ value: Int, for setting: LightSetting) async throws {}

        func remove() async throws { scenes.names.removeAll { $0 == name } }
    }
#endif
