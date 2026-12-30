// Copyright (c) 2026 tbaur
//
// Licensed under the Apache License, Version 2.0
// See LICENSE file for full license text

import HomeKit

/// Finds the lights in Apple Home, and finds them again when the home changes.
@MainActor
final class HomeKitSource: NSObject, LightSource {
    private(set) var isDenied = false
    private(set) var lights: [Light]?
    var onChange: (() -> Void)?

    private let manager = HMHomeManager()

    override init() {
        super.init()
        manager.delegate = self
    }

    private func updateAccess(_ status: HMHomeManagerAuthorizationStatus) {
        isDenied =
            status.contains(.restricted) || (status.contains(.determined) && !status.contains(.authorized))
        onChange?()
    }

    private func reload() {
        lights = manager.homes.flatMap { home in
            home.delegate = self
            return home.accessories.flatMap { accessory in
                let bulbs = accessory.services.filter { $0.characteristic(for: .colorTemperature) != nil }
                if !bulbs.isEmpty { accessory.delegate = self }
                return bulbs.compactMap { Light($0, isOnlyLight: bulbs.count == 1, accessory: accessory, home: home) }
            }
        }
        updateAccess(manager.authorizationStatus)
    }
}

// HomeKit calls its delegates on the main queue.
extension HomeKitSource: HMHomeManagerDelegate {
    nonisolated func homeManagerDidUpdateHomes(_ manager: HMHomeManager) {
        MainActor.assumeIsolated { reload() }
    }

    nonisolated func homeManager(_ manager: HMHomeManager, didUpdate status: HMHomeManagerAuthorizationStatus) {
        // This can arrive before the homes do, so it must not mark them as loaded.
        MainActor.assumeIsolated { updateAccess(status) }
    }
}

extension HomeKitSource: HMHomeDelegate {
    nonisolated func home(_ home: HMHome, didAdd accessory: HMAccessory) {
        MainActor.assumeIsolated { reload() }
    }

    nonisolated func home(_ home: HMHome, didRemove accessory: HMAccessory) {
        MainActor.assumeIsolated { reload() }
    }

    nonisolated func home(_ home: HMHome, didUpdate room: HMRoom, for accessory: HMAccessory) {
        MainActor.assumeIsolated { reload() }
    }

    nonisolated func home(_ home: HMHome, didUpdateNameFor room: HMRoom) {
        MainActor.assumeIsolated { reload() }
    }
}

extension HomeKitSource: HMAccessoryDelegate {
    nonisolated func accessoryDidUpdateName(_ accessory: HMAccessory) {
        MainActor.assumeIsolated { reload() }
    }

    nonisolated func accessory(_ accessory: HMAccessory, didUpdateNameFor service: HMService) {
        MainActor.assumeIsolated { reload() }
    }

    nonisolated func accessoryDidUpdateServices(_ accessory: HMAccessory) {
        MainActor.assumeIsolated { reload() }
    }
}

/// One light in Apple Home.
private struct HomeKitLight: LightDevice {
    let home: HMHome
    let characteristics: [LightSetting: HMCharacteristic]

    var sceneNames: [String] { home.actionSets.map(\.name) }

    func read(_ setting: LightSetting) async throws -> Int? {
        guard let characteristic = characteristics[setting] else { return nil }
        // Without this, `value` is only what HomeKit remembers.
        try await characteristic.readValue()
        return (characteristic.value as? NSNumber).flatMap { Int(exactly: $0.doubleValue.rounded()) }
    }

    func write(_ value: Int, to setting: LightSetting) async throws {
        try await characteristics[setting]?.writeValue(setting.number(value))
    }

    func addScene(named name: String) async throws -> any LightScene {
        HomeKitScene(light: self, actionSet: try await home.addActionSet(named: name))
    }
}

private struct HomeKitScene: LightScene {
    let light: HomeKitLight
    let actionSet: HMActionSet

    func add(_ value: Int, for setting: LightSetting) async throws {
        guard let characteristic = light.characteristics[setting] else { return }
        try await actionSet.addAction(
            HMCharacteristicWriteAction<NSCopying>(
                characteristic: characteristic, targetValue: setting.number(value)))
    }

    func remove() async throws {
        try await light.home.removeActionSet(actionSet)
    }
}

extension Light {
    /// Nil if the service has no color temperature setting.
    fileprivate init?(_ service: HMService, isOnlyLight: Bool, accessory: HMAccessory, home: HMHome) {
        guard let temperature = service.characteristic(for: .colorTemperature) else { return nil }
        let found = LightSetting.allCases.compactMap { setting in
            service.characteristic(for: setting).map { (setting, $0) }
        }
        let characteristics = Dictionary(uniqueKeysWithValues: found)
        self.init(
            id: temperature.uniqueIdentifier,
            name: Self.name(accessory: accessory.name, service: service.name, isOnlyLight: isOnlyLight),
            room: accessory.room?.name,
            home: home.name,
            range: try? MiredRange(
                minimum: temperature.metadata?.minimumValue?.intValue,
                maximum: temperature.metadata?.maximumValue?.intValue,
                step: temperature.metadata?.stepValue?.intValue
            ),
            settings: Set(characteristics.keys),
            device: HomeKitLight(home: home, characteristics: characteristics)
        )
    }
}

extension HMService {
    fileprivate func characteristic(for setting: LightSetting) -> HMCharacteristic? {
        characteristics.first { $0.characteristicType == setting.characteristicType }
    }
}

extension LightSetting {
    fileprivate var characteristicType: String {
        switch self {
        case .power: HMCharacteristicTypePowerState
        case .brightness: HMCharacteristicTypeBrightness
        case .colorTemperature: HMCharacteristicTypeColorTemperature
        case .hue: HMCharacteristicTypeHue
        case .saturation: HMCharacteristicTypeSaturation
        }
    }

    /// HomeKit wants a boolean for power and a number for everything else.
    fileprivate func number(_ value: Int) -> NSNumber {
        self == .power ? NSNumber(value: value != 0) : NSNumber(value: value)
    }
}
