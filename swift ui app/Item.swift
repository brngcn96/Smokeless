//
//  Item.swift
//  swift ui app
//
//  Created by barangocen on 24.08.2026.
//

import Foundation
import SwiftData

@Model
final class Item {
    var timestamp: Date
    
    init(timestamp: Date) {
        self.timestamp = timestamp
    }
}
