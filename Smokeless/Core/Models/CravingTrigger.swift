//
//  CravingTrigger.swift
//  Smokeless
//

import Foundation

/// İsteği tetikleyen durum.
///
/// `Codable` olduğu için SwiftData bunu doğrudan saklayabiliyor — ayrı bir tablo
/// veya raw string alanı gerekmiyor.
/// `nonisolated` neden: projede `SWIFT_DEFAULT_ACTOR_ISOLATION = MainActor` açık,
/// yani bu enum ve `title`/`systemImage` property'leri varsayılan olarak `@MainActor`
/// olurdu. `CravingAggregator` gibi `nonisolated` hesap katmanları o zaman
/// `title`'a erişemezdi:
///
///     error: main actor-isolated property 'title' can not be referenced
///            from a nonisolated context
///
/// Değişmez bir enum olduğu için her yerden okunması güvenli.
nonisolated enum CravingTrigger: String, Codable, CaseIterable, Identifiable, Sendable {
    case coffee
    case stress
    case meal
    case social
    case alcohol
    case boredom
    case other

    var id: Self { self }

    var title: LocalizedStringResource {
        switch self {
        case .coffee: "Kahve"
        case .stress: "Stres"
        case .meal: "Yemek sonrası"
        case .social: "Sosyal ortam"
        case .alcohol: "Alkol"
        case .boredom: "Can sıkıntısı"
        case .other: "Diğer"
        }
    }

    var systemImage: String {
        switch self {
        case .coffee: "cup.and.saucer.fill"
        case .stress: "bolt.fill"
        case .meal: "fork.knife"
        case .social: "person.2.fill"
        case .alcohol: "wineglass.fill"
        case .boredom: "hourglass"
        case .other: "questionmark.circle.fill"
        }
    }
}
