// Copyright (c) 2026 tbaur
//
// Licensed under the Apache License, Version 2.0
// See LICENSE file for full license text

import Foundation

enum LightSelection {
    /// The light to select before the user picks one: the one they chose last time, or the only one there is.
    static func initial(remembered: UUID?, available: [UUID]) -> UUID? {
        if let remembered, available.contains(remembered) { return remembered }
        return available.count == 1 ? available.first : nil
    }
}
