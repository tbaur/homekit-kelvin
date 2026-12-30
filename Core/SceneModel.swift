// Copyright (c) 2026 tbaur
//
// Licensed under the Apache License, Version 2.0
// See LICENSE file for full license text

import Foundation
import Observation

enum SceneError: Error, Equatable, LocalizedError {
    case nameTaken(String)
    case notConfirmed(wanted: String, actual: String?)
    case unfinished(name: String, reason: String, cleanup: String)

    var errorDescription: String? {
        switch self {
        case .nameTaken(let name):
            "You already have a scene named \"\(name)\". Pick another name. This app never changes a scene you already have."
        case .notConfirmed(let wanted, let actual?):
            "The app asked for \(wanted), but the light is at \(actual)."
        case .notConfirmed(let wanted, nil):
            "The app asked for \(wanted), but the light didn't say what it's set to."
        case .unfinished(let name, let reason, let cleanup):
            """
            The scene wasn't saved: \(reason)
            Part of it is still in your home, and removing it didn't work either: \(cleanup)
            Please delete "\(name)" in the Home app.
            """
        }
    }
}

/// How the last read of the selected light went.
enum CurrentSettings: Equatable {
    case known(LightReading)
    case failed(String)
}

/// Everything the window shows and does.
@MainActor
@Observable
final class SceneModel {
    private(set) var lights: [Light] = []
    private(set) var hasLoaded = false
    private(set) var isDenied = false
    private(set) var isBusy = false
    private(set) var message: String?
    /// Nil until the selected light is read for the first time. A later read changes it only when it is done, so that the
    /// window doesn't move in between.
    private(set) var current: CurrentSettings?
    private(set) var isReading = false
    private(set) var selectedID: UUID?
    /// Goes up with every selection. A light that is gone and comes back has the same ID, but has to be read again.
    private(set) var selectionCount = 0
    var entry = TemperatureEntry(kelvin: 2800)
    var brightness = BrightnessEntry()
    var turnsOn = true
    private var customSceneName: String?

    @ObservationIgnored private let source: any LightSource
    @ObservationIgnored private var remembered: UUID?
    @ObservationIgnored private let remember: (UUID) -> Void
    @ObservationIgnored private var lastRead = 0

    /// - Parameters:
    ///   - source: Where the lights come from.
    ///   - remembered: The light that the user chose last time.
    ///   - remember: Stores the light that the user chooses, for next time.
    init(source: any LightSource, remembered: UUID? = nil, remember: @escaping (UUID) -> Void = { _ in }) {
        self.source = source
        self.remembered = remembered
        self.remember = remember
        source.onChange = { [weak self] in self?.reload() }
        reload()
    }

    /// Follows the light and the typed temperature until the user types a name of their own.
    var sceneName: String {
        get { customSceneName ?? suggestedSceneName }
        set { customSceneName = newValue == suggestedSceneName ? nil : newValue }
    }

    private var suggestedSceneName: String { entry.suggestedSceneName(for: selected?.name) }

    private var trimmedSceneName: String { sceneName.trimmingCharacters(in: .whitespacesAndNewlines) }

    var selected: Light? { lights.first { $0.id == selectedID } }

    var canSet: Bool {
        guard !isBusy, let selected, (try? settings(for: selected)) != nil else { return false }
        // Until the light is read, the brightness field is empty, and a scene would be saved without it.
        return current != nil
    }

    var canSave: Bool { canSet && !trimmedSceneName.isEmpty }

    /// The light and its room. The home is added only if there is more than one.
    func label(for light: Light) -> String {
        let hasManyHomes = lights.contains { $0.home != light.home }
        let place = [light.room, hasManyHomes || light.room == nil ? light.home : nil].compactMap(\.self)
        return "\(light.name) (\(place.joined(separator: ", ")))"
    }

    /// What to show for one setting of the selected light. Every setting always has a text, so that no row comes or goes.
    func currentText(for setting: LightSetting) -> String {
        switch current {
        case nil: "…"
        case .known(let reading): reading.text(for: setting) ?? "Couldn't read"
        case .failed: "Couldn't read"
        }
    }

    /// Selects a light for the user, and remembers it for the next time the app opens.
    func choose(_ id: UUID?) {
        select(id)
        if let id {
            remembered = id
            remember(id)
        }
    }

    /// What the light would get for the typed numbers.
    func settings(for light: Light) throws -> LightSettings {
        guard let range = light.range else { throw ColorTemperatureError.invalidRange }
        return LightSettings(
            mired: try range.mired(for: entry.target()),
            brightness: light.settings.contains(.brightness) ? try brightness.target() : nil
        )
    }

    /// Reads what the selected light is set to. Only the newest read counts, because an older one can finish after it.
    func readCurrent() async {
        guard let light = selected else { return }
        lastRead += 1
        let thisRead = lastRead
        isReading = true
        let result: CurrentSettings
        do {
            result = .known(try await light.read())
        } catch {
            result = .failed(error.localizedDescription)
        }
        guard thisRead == lastRead else { return }
        isReading = false
        current = result
        if case .known(let reading) = result { brightness.reported = reading.brightness }
    }

    /// Writes the settings to the light, then reads them back from the light to confirm them.
    func setNow() async {
        let turnsOn = turnsOn
        await run(thenRead: true) { light, settings in
            let device = light.device
            if turnsOn, light.settings.contains(.power) { try await device.write(1, to: .power) }
            try await device.write(settings.mired, to: .colorTemperature)
            // Some lights turn on when their brightness is written, so an unchanged brightness is not sent.
            if let percent = settings.brightness, try await device.read(.brightness) != percent {
                try await device.write(percent, to: .brightness)
            }

            let mired = try await device.read(.colorTemperature)
            guard mired == settings.mired else {
                throw SceneError.notConfirmed(
                    wanted: MiredRange.label(forMired: settings.mired), actual: mired.map(MiredRange.label(forMired:)))
            }
            guard let wanted = settings.brightness else { return "\(light.name) is now at \(settings.label)." }
            // A light that doesn't count in whole percents can be 1% off.
            let percent = try await device.read(.brightness)
            guard let percent, abs(percent - wanted) <= 1 else {
                throw SceneError.notConfirmed(wanted: "\(wanted)%", actual: percent.map { "\($0)%" })
            }
            return "\(light.name) is now at \(LightSettings(mired: settings.mired, brightness: percent).label)."
        }
    }

    /// Saves the settings as a new scene in the light's home. It never changes a scene that already exists.
    func createScene() async {
        let name = trimmedSceneName
        let turnsOn = turnsOn
        await run { light, settings in
            guard !light.device.sceneNames.contains(where: { $0.localizedCaseInsensitiveCompare(name) == .orderedSame })
            else { throw SceneError.nameTaken(name) }

            let scene = try await light.device.addScene(named: name)
            do {
                try await scene.add(settings.mired, for: .colorTemperature)
                if let percent = settings.brightness { try await scene.add(percent, for: .brightness) }
                if turnsOn, light.settings.contains(.power) { try await scene.add(1, for: .power) }
            } catch {
                // Do not leave a half-built scene behind.
                do {
                    try await scene.remove()
                } catch let cleanupError {
                    throw SceneError.unfinished(
                        name: name, reason: error.localizedDescription, cleanup: cleanupError.localizedDescription)
                }
                throw error
            }
            return "Saved the scene \"\(name)\" with \(settings.label)."
        }
    }

    /// Does one thing at a time, and shows how it went. The user can type and choose another light in the meantime, so the
    /// work uses only what it was given at the start.
    private func run(
        thenRead: Bool = false, _ work: @MainActor (Light, LightSettings) async throws -> String
    ) async {
        guard let light = selected, !isBusy else { return }
        isBusy = true
        defer { isBusy = false }
        message = nil
        let result: String
        var failed = false
        do {
            result = try await work(light, settings(for: light))
        } catch {
            result = error.localizedDescription
            failed = true
        }
        if thenRead, selectedID == light.id { await readCurrent() }
        // An error doesn't say which light it is about, and by now another one can be selected.
        message = failed && selectedID != light.id ? "\(light.name): \(result)" : result
    }

    /// Forgets what is known about the light before this one: its settings, its brightness and the last result.
    private func select(_ id: UUID?) {
        guard id != selectedID else { return }
        selectedID = id
        selectionCount += 1
        lastRead += 1
        isReading = false
        current = nil
        brightness.reported = nil
        message = nil
    }

    private func reload() {
        isDenied = source.isDenied
        guard let found = source.lights else { return }
        lights = found
        // Not sorted in place, because a label depends on the other lights.
        lights = found.sorted { label(for: $0).localizedStandardCompare(label(for: $1)) == .orderedAscending }
        hasLoaded = true
        if selected == nil { select(LightSelection.initial(remembered: remembered, available: lights.map(\.id))) }
    }
}
