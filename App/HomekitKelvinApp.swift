// Copyright (c) 2026 tbaur
//
// Licensed under the Apache License, Version 2.0
// See LICENSE file for full license text

import SwiftUI

@main
struct HomekitKelvinApp: App {
    @State private var model = makeModel()

    var body: some Scene {
        WindowGroup { ContentView(model: model) }
    }

    private static func makeModel() -> SceneModel {
        #if DEMO
            return SceneModel(source: SampleHome())
        #else
            let key = "lastLight"
            return SceneModel(
                source: HomeKitSource(),
                remembered: UserDefaults.standard.string(forKey: key).flatMap(UUID.init(uuidString:)),
                remember: { UserDefaults.standard.set($0.uuidString, forKey: key) }
            )
        #endif
    }
}
