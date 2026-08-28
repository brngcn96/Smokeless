//
//  InsightsRange.swift
//  swift ui app
//
//  Created by barangocen on 27.08.2026.
//

import Foundation

/// İstatistik ekranındaki zaman aralığı seçenekleri.
nonisolated enum InsightsRange: String, CaseIterable, Identifiable {
    case week
    case month
    case all

    var id: Self { self }

    var title: String {
        switch self {
        case .week: "7 gün"
        case .month: "30 gün"
        case .all: "Tümü"
        }
    }

    /// Kaç günlük pencere. `nil` = sınır yok.
    var days: Int? {
        switch self {
        case .week: 7
        case .month: 30
        case .all: nil
        }
    }
}
