//
//  JournalFilter.swift
//  swift ui app
//
//  Created by barangocen on 26.08.2026.
//

import Foundation
import SwiftData

/// Günlük listesindeki filtre seçenekleri.
enum JournalFilter: String, CaseIterable, Identifiable {
    case all
    case resisted
    case smoked

    var id: Self { self }

    var title: String {
        switch self {
        case .all: "Tümü"
        case .resisted: "Direndim"
        case .smoked: "İçtim"
        }
    }

    /// `nil` = filtre yok, hepsini getir.
    ///
    /// Not: burada `return` yazmak zorundayız. Diğer property'lerdeki gibi kısa
    /// switch-ifadesi (`case .all: nil`) yazsaydık derlenmezdi:
    ///
    ///     error: cannot convert value of type 'ExpressibleByNilLiteral'
    ///            to specified type 'Predicate<CravingLog>'
    ///
    /// Sebebi: switch-ifadesi (switch expression) tüm dalların **aynı tipte** olmasını
    /// bekliyor. Çıplak `nil`'in kendi başına bir tipi yok ve derleyici bu konumda
    /// onu `Optional<Predicate<CravingLog>>.none`'a yükseltemiyor. Açık `return`
    /// kullanınca her dal ayrı ayrı dönüş tipine göre çözümleniyor ve sorun kalkıyor.
    var predicate: Predicate<CravingLog>? {
        switch self {
        case .all:
            return nil
        case .resisted:
            return #Predicate<CravingLog> { $0.resisted }
        case .smoked:
            return #Predicate<CravingLog> { !$0.resisted }
        }
    }
}
