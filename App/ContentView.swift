// Copyright (c) 2026 tbaur
//
// Licensed under the Apache License, Version 2.0
// See LICENSE file for full license text

import SwiftUI

struct ContentView: View {
    @Bindable var model: SceneModel

    var body: some View {
        Form {
            Section("Light") {
                if model.isDenied {
                    Text(
                        "This app needs access to your home. Turn it on in System Settings > Privacy & Security > HomeKit, "
                            + "then open the app again.")
                } else if !model.hasLoaded {
                    ProgressView("Loading your home")
                } else if model.lights.isEmpty {
                    Text("There are no lights in your home that can change their color temperature.")
                } else {
                    Picker("Light", selection: Binding(get: { model.selectedID }, set: { model.choose($0) })) {
                        Text("Choose a light").tag(UUID?.none)
                        ForEach(model.lights) { Text(model.label(for: $0)).tag(Optional($0.id)) }
                    }
                    if let light = model.selected { LabeledContent("Supported range", value: rangeText(light)) }
                }
            }
            if let light = model.selected {
                Section("Right now") {
                    ForEach(LightSetting.allCases.filter(light.settings.contains), id: \.self) { setting in
                        LabeledContent(setting.rawValue, value: model.currentText(for: setting))
                    }
                    if case .failed(let reason) = model.current { Text(reason).foregroundStyle(.red) }
                    Button("Refresh") { Task { await model.readCurrent() } }
                        .frame(maxWidth: .infinity, alignment: .leading)
                        // An overlay, so that the row keeps its height.
                        .overlay(alignment: .trailing) { if model.isReading { ProgressView() } }
                }
            }
            Section("Change to") {
                LabeledContent("Kelvin") {
                    numberField(
                        "Kelvin",
                        text: Binding(
                            get: { model.entry.kelvinText }, set: { model.entry.editKelvin($0) }))
                }
                LabeledContent("Mired") {
                    numberField(
                        "Mired",
                        text: Binding(
                            get: { model.entry.miredText }, set: { model.entry.editMired($0) }))
                }
                if let light = model.selected, light.settings.contains(.brightness) {
                    LabeledContent("Brightness (%)") {
                        numberField(
                            "Brightness", prompt: model.current == nil ? "" : "Leave as is",
                            text: Binding(get: { model.brightness.text }, set: { model.brightness.edit($0) }))
                    }
                }
                if let light = model.selected {
                    switch resolved(light) {
                    case .success(let settings):
                        LabeledContent("Will be set to", value: settings.label)
                    case .failure(let error):
                        Text(error.localizedDescription).foregroundStyle(.red)
                    }
                }
                Toggle("Turn the light on too", isOn: $model.turnsOn)
                Button("Set the light now") { Task { await model.setNow() } }
                    .disabled(!model.canSet)
            }
            Section("Scene") {
                TextField("Scene name", text: $model.sceneName)
                Button("Save the scene") { Task { await model.createScene() } }
                    .disabled(!model.canSave)
            }
        }
        .safeAreaInset(edge: .bottom, spacing: 0) { resultBar }
        // The number pad on an iPhone has no key that closes it.
        .scrollDismissesKeyboard(.interactively)
        .task(id: model.selectionCount) { await model.readCurrent() }
    }

    /// Always there and always in view, so that a result neither moves the window nor appears out of sight.
    private var resultBar: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text("Result").font(.footnote.weight(.semibold)).foregroundStyle(.secondary)
            Group {
                if model.isBusy {
                    Text("Working…").foregroundStyle(.secondary)
                } else if let message = model.message {
                    Text(message).textSelection(.enabled)
                } else {
                    Text("Nothing yet").foregroundStyle(.secondary)
                }
            }
            .lineLimit(2...)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, 40)
        .padding(.vertical, 12)
        .background(.bar)
        .overlay(alignment: .top) { Divider() }
    }

    /// What the light would get for the typed numbers, or why they can't be used.
    private func resolved(_ light: Light) -> Result<LightSettings, any Error> {
        Result { try model.settings(for: light) }
    }

    private func numberField(_ title: String, prompt: String? = nil, text: Binding<String>) -> some View {
        TextField(title, text: text, prompt: prompt.map { Text($0) })
            .keyboardType(.numberPad)
            .multilineTextAlignment(.trailing)
            .monospacedDigit()
    }

    private func rangeText(_ light: Light) -> String {
        guard let range = light.range else { return "Unknown" }
        let warmest = MiredRange.kelvin(forMired: range.maximum)
        let coolest = MiredRange.kelvin(forMired: range.minimum)
        return "\(warmest)K to \(coolest)K (\(range.minimum) to \(range.maximum) mireds)"
    }
}

#if DEBUG
    #Preview { ContentView(model: SceneModel(source: SampleHome())) }
#endif
