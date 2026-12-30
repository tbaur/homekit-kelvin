// Copyright (c) 2026 tbaur
//
// Licensed under the Apache License, Version 2.0
// See LICENSE file for full license text

import Foundation
import Testing

@testable import HomekitKelvinCore

@MainActor
struct FindingLights {
    private let lamp = Light.standIn(StandInDevice([.colorTemperature: 250]), name: "Lamp 10")
    private let shelf = Light.standIn(StandInDevice([.colorTemperature: 250]), name: "Lamp 9")

    @Test func waitsForTheHomeToLoad() {
        let source = StandInSource()
        let model = SceneModel(source: source)
        #expect(!model.hasLoaded)
        source.change(to: [])
        #expect(model.hasLoaded)
        #expect(model.lights.isEmpty)
    }

    @Test func noticesWhenAccessIsRefusedBeforeTheHomeLoads() {
        let source = StandInSource()
        let model = SceneModel(source: source)
        source.isDenied = true
        source.change(to: nil)
        #expect(model.isDenied)
        #expect(!model.hasLoaded)
    }

    @Test func sortsTheLightsTheWayPeopleCount() {
        #expect(SceneModel(source: StandInSource([lamp, shelf])).lights.map(\.name) == ["Lamp 9", "Lamp 10"])
    }

    @Test func addsTheHomeToTheLabelOnlyWhenItIsNeeded() {
        let device = StandInDevice([.colorTemperature: 250])
        let noRoom = Light.standIn(device, name: "Porch", room: nil)
        let one = SceneModel(source: StandInSource([lamp, noRoom]))
        #expect(one.lights.map(one.label(for:)) == ["Lamp 10 (Zone One)", "Porch (Home)"])
        let elsewhere = Light.standIn(device, name: "Porch", home: "Second Home")
        let two = SceneModel(source: StandInSource([lamp, elsewhere]))
        #expect(two.lights.map(two.label(for:)) == ["Lamp 10 (Zone One, Home)", "Porch (Zone One, Second Home)"])
    }

    @Test func remembersTheChosenLight() {
        var stored: UUID?
        let source = StandInSource([lamp, shelf])
        let model = SceneModel(source: source) { stored = $0 }
        #expect(model.selectedID == nil)
        model.choose(lamp.id)
        #expect(stored == lamp.id)
        #expect(SceneModel(source: source, remembered: stored).selectedID == lamp.id)
    }

    @Test func keepsTheSelectionWhenTheHomeChanges() {
        let source = StandInSource([lamp, shelf])
        let model = SceneModel(source: source, remembered: shelf.id)
        source.change(to: [shelf])
        #expect(model.selectedID == shelf.id)
    }

    @Test func dropsALightThatIsGoneAndPicksItAgainWhenItReturns() {
        let other = Light.standIn(StandInDevice([.colorTemperature: 250]), name: "Other")
        let source = StandInSource([lamp, shelf, other])
        let model = SceneModel(source: source)
        model.choose(lamp.id)
        source.change(to: [shelf, other])
        #expect(model.selectedID == nil)
        let count = model.selectionCount
        source.change(to: [lamp, shelf, other])
        #expect(model.selectedID == lamp.id)
        // The window reads the light again when this changes.
        #expect(model.selectionCount > count)
    }
}

@MainActor
struct ReadingALight {
    private let device = StandInDevice([.power: 1, .brightness: 80, .colorTemperature: 250])

    @Test func showsTheLightAndFillsInItsBrightness() async {
        let model = SceneModel(source: StandInSource([.standIn(device)]))
        #expect(model.current == nil)
        #expect(model.currentText(for: .power) == "…")
        #expect(!model.canSet)
        await model.readCurrent()
        #expect(model.currentText(for: .brightness) == "80%")
        #expect(model.current == .known(LightReading(isOn: true, brightness: 80, mired: 250)))
        #expect(model.brightness.text == "80")
        #expect(model.canSet)
    }

    @Test func saysWhyALightCannotBeRead() async {
        device.readErrors = [
            .power: StandInError("No answer."), .brightness: StandInError("No answer."),
            .colorTemperature: StandInError("No answer."),
        ]
        let model = SceneModel(source: StandInSource([.standIn(device)]))
        await model.readCurrent()
        #expect(model.current == .failed("No answer."))
        #expect(model.currentText(for: .power) == "Couldn't read")
        #expect(!model.isReading)
    }

    @Test func saysWhichSettingCannotBeRead() async {
        device.readErrors[.brightness] = StandInError("No answer.")
        let model = SceneModel(source: StandInSource([.standIn(device)]))
        await model.readCurrent()
        #expect(model.currentText(for: .power) == "On")
        #expect(model.currentText(for: .brightness) == "Couldn't read")
    }

    @Test func keepsShowingTheLastValuesWhileItReadsAgain() async {
        let model = SceneModel(source: StandInSource([.standIn(device)]))
        await model.readCurrent()
        let known = model.current
        device.values[.brightness] = 30
        device.beforeRead = { _ in
            #expect(model.isReading)
            #expect(model.current == known)
            #expect(model.canSet)
        }
        await model.readCurrent()
        #expect(!model.isReading)
        #expect(model.currentText(for: .brightness) == "30%")
    }

    @Test func anotherLightStartsWithoutTheResultsOfTheOneBefore() async {
        let first = Light.standIn(device)
        let second = Light.standIn(StandInDevice([.brightness: 20, .colorTemperature: 300]), name: "Shelf")
        let model = SceneModel(source: StandInSource([first, second]), remembered: first.id)
        await model.readCurrent()
        await model.setNow()
        #expect(model.message != nil)
        model.choose(second.id)
        #expect(model.message == nil)
        #expect(model.current == nil)
        #expect(model.brightness.text == "")
    }

    @Test func ignoresAReadThatFinishesAfterAnotherLightIsChosen() async {
        let first = Light.standIn(device)
        let second = Light.standIn(StandInDevice([.brightness: 20, .colorTemperature: 300]), name: "Shelf")
        let model = SceneModel(source: StandInSource([first, second]), remembered: first.id)
        device.beforeRead = { setting in
            guard setting == .colorTemperature else { return }
            model.choose(second.id)
            await model.readCurrent()
        }
        await model.readCurrent()
        #expect(model.current == .known(LightReading(brightness: 20, mired: 300)))
        #expect(model.brightness.text == "20")
    }
}

@MainActor
struct SettingALight {
    private let device = StandInDevice([.power: 0, .brightness: 80, .colorTemperature: 250])

    private func model(_ light: Light? = nil) async -> SceneModel {
        let model = SceneModel(source: StandInSource([light ?? .standIn(device)]))
        await model.readCurrent()
        return model
    }

    @Test func turnsTheLightOnAndConfirmsTheColor() async {
        let model = await model()
        await model.setNow()
        // The brightness is the one the light has, so it is not sent.
        #expect(device.calls == [.write(.power, 1), .write(.colorTemperature, 357)])
        #expect(model.message == "Desk Lamp is now at 357 mireds (2801K), 80% brightness.")
        #expect(model.current == .known(LightReading(isOn: true, brightness: 80, mired: 357)))
        #expect(!model.isBusy)
    }

    @Test func sendsABrightnessThatDiffers() async {
        let model = await model()
        model.brightness.edit("45")
        await model.setNow()
        #expect(device.calls == [.write(.power, 1), .write(.colorTemperature, 357), .write(.brightness, 45)])
        #expect(model.message == "Desk Lamp is now at 357 mireds (2801K), 45% brightness.")
    }

    @Test func leavesThePowerAndAClearedBrightnessAlone() async {
        let model = await model()
        model.turnsOn = false
        model.brightness.edit("")
        await model.setNow()
        #expect(device.calls == [.write(.colorTemperature, 357)])
        #expect(model.message == "Desk Lamp is now at 357 mireds (2801K).")
    }

    @Test func setsALightThatHasOnlyAColorTemperature() async {
        let device = StandInDevice([.colorTemperature: 250])
        let model = await model(.standIn(device))
        model.brightness.edit("not a number")
        #expect(model.canSet)
        await model.setNow()
        #expect(device.calls == [.write(.colorTemperature, 357)])
    }

    @Test func saysWhenTheLightEndsUpWithAnotherColor() async {
        device.stored = { $0 == .colorTemperature ? 350 : $1 }
        let model = await model()
        await model.setNow()
        #expect(
            model.message == "The app asked for 357 mireds (2801K), but the light is at 350 mireds (2857K).")
    }

    @Test func saysWhenTheLightDoesNotAnswerWithAValue() async {
        let model = await model()
        device.beforeRead = { [device] setting in
            if setting == .colorTemperature { device.values[setting] = nil }
        }
        await model.setNow()
        #expect(
            model.message == "The app asked for 357 mireds (2801K), but the light didn't say what it's set to.")
    }

    @Test(arguments: [
        (44, "Desk Lamp is now at 357 mireds (2801K), 44% brightness."),
        (43, "The app asked for 45%, but the light is at 43%."),
    ])
    func acceptsABrightnessThatIsOnePercentOff(stored: Int, message: String) async {
        device.stored = { $0 == .brightness ? stored : $1 }
        let model = await model()
        model.brightness.edit("45")
        await model.setNow()
        #expect(model.message == message)
    }

    @Test func showsAnErrorFromTheLight() async {
        device.writeErrors[.colorTemperature] = StandInError("The light is offline.")
        let model = await model()
        await model.setNow()
        #expect(model.message == "The light is offline.")
        #expect(!model.isBusy)
    }

    @Test func ignoresWhatIsTypedWhileItWorks() async {
        let model = await model()
        device.beforeRead = { _ in
            model.entry.editKelvin("4000")
            model.turnsOn = false
        }
        await model.setNow()
        #expect(device.calls == [.write(.power, 1), .write(.colorTemperature, 357)])
        #expect(model.message == "Desk Lamp is now at 357 mireds (2801K), 80% brightness.")
    }

    @Test func namesTheLightWhenAnotherOneIsChosenBeforeItFails() async {
        let slow = Light.standIn(device)
        let other = Light.standIn(StandInDevice([.colorTemperature: 300]), name: "Shelf")
        let model = SceneModel(source: StandInSource([slow, other]), remembered: slow.id)
        await model.readCurrent()
        device.stored = { $0 == .colorTemperature ? 350 : $1 }
        device.beforeRead = { _ in model.choose(other.id) }
        await model.setNow()
        #expect(
            model.message
                == "Desk Lamp: The app asked for 357 mireds (2801K), but the light is at 350 mireds (2857K).")
        // The window reads the other light by itself, because the selection changed.
        #expect(model.current == nil)
    }

    @Test func namesTheLightWhenAnotherOneIsChosenDuringTheLastRead() async {
        let slow = Light.standIn(device)
        let other = Light.standIn(StandInDevice([.colorTemperature: 300]), name: "Shelf")
        let model = SceneModel(source: StandInSource([slow, other]), remembered: slow.id)
        await model.readCurrent()
        device.writeErrors[.colorTemperature] = StandInError("The light is offline.")
        // After the failed write, the only read is the one that updates the window.
        device.beforeRead = { _ in model.choose(other.id) }
        await model.setNow()
        #expect(model.message == "Desk Lamp: The light is offline.")
    }

    @Test func refusesNumbersThatTheLightCannotShow() async {
        let model = await model()
        model.entry.editKelvin("9000")
        #expect(!model.canSet)
        #expect(!model.canSave)
        await model.setNow()
        #expect(device.calls.isEmpty)
        #expect(model.message == "This light can't show 9000K. It can do 2000K to 6536K.")
    }

    @Test func refusesALightWithARangeThatMakesNoSense() async {
        let model = await model(.standIn(device, range: nil))
        #expect(!model.canSet)
        await model.setNow()
        #expect(device.calls.isEmpty)
        #expect(model.message == "The light reported a color temperature range that makes no sense.")
    }

    @Test func doesOneThingAtATime() async {
        let model = await model()
        device.beforeRead = { _ in
            guard model.isBusy else { return }
            #expect(!model.canSet)
            await model.createScene()
        }
        await model.setNow()
        #expect(device.calls == [.write(.power, 1), .write(.colorTemperature, 357)])
    }
}

@MainActor
struct SavingAScene {
    private let device = StandInDevice([.power: 1, .brightness: 80, .colorTemperature: 250])

    private func model() async -> SceneModel {
        let model = SceneModel(source: StandInSource([.standIn(device)]))
        await model.readCurrent()
        return model
    }

    @Test func savesTheColorTheBrightnessAndThePower() async {
        let model = await model()
        await model.createScene()
        #expect(
            device.calls == [
                .addScene("Desk Lamp 2800K"), .addToScene(.colorTemperature, 357), .addToScene(.brightness, 80),
                .addToScene(.power, 1),
            ])
        #expect(model.message == "Saved the scene \"Desk Lamp 2800K\" with 357 mireds (2801K), 80% brightness.")
    }

    @Test func leavesOutWhatTheUserSwitchedOff() async {
        let model = await model()
        model.turnsOn = false
        model.brightness.edit("")
        model.sceneName = "  Reading "
        await model.createScene()
        #expect(device.calls == [.addScene("Reading"), .addToScene(.colorTemperature, 357)])
    }

    @Test func neverChangesASceneThatExists() async {
        device.sceneNames = ["desk lamp 2800k"]
        let model = await model()
        await model.createScene()
        #expect(device.calls.isEmpty)
        #expect(
            model.message == "You already have a scene named \"Desk Lamp 2800K\". "
                + "Pick another name. This app never changes a scene you already have.")
    }

    @Test func removesASceneThatItCannotFinish() async {
        device.sceneErrors[.brightness] = StandInError("The home is offline.")
        let model = await model()
        await model.createScene()
        #expect(
            device.calls == [.addScene("Desk Lamp 2800K"), .addToScene(.colorTemperature, 357), .removeScene])
        #expect(model.message == "The home is offline.")
    }

    @Test func saysWhichUnfinishedSceneToDelete() async {
        device.sceneErrors[.colorTemperature] = StandInError("The home is offline.")
        device.removeError = StandInError("Still offline.")
        let model = await model()
        await model.createScene()
        #expect(
            model.message == """
                The scene wasn't saved: The home is offline.
                Part of it is still in your home, and removing it didn't work either: Still offline.
                Please delete "Desk Lamp 2800K" in the Home app.
                """)
    }

    @Test func needsAName() async {
        let model = await model()
        model.sceneName = " "
        #expect(model.canSet)
        #expect(!model.canSave)
    }

    @Test func theNameFollowsTheNumberUntilItIsTyped() async {
        let model = await model()
        #expect(model.sceneName == "Desk Lamp 2800K")
        model.entry.editKelvin("4000")
        #expect(model.sceneName == "Desk Lamp 4000K")
        model.sceneName = "Reading"
        model.entry.editKelvin("2700")
        #expect(model.sceneName == "Reading")
        model.sceneName = "Desk Lamp 2700K"
        model.entry.editKelvin("3000")
        #expect(model.sceneName == "Desk Lamp 3000K")
    }
}
