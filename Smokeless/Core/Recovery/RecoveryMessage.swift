//
//  RecoveryMessage.swift
//  Smokeless
//

import Foundation
import SwiftUI

/// İsli Pofi'nin penceresindeki motivasyon mesajı (Faz 11 Parça 5). Bırakmadan beri geçen
/// süreye göre değişiyor; her aşamanın bir anahtarı var.
///
/// **Firebase'e hazır:** ham değer (ör. `recovery_message_week_1`) Faz 15'te Remote
/// Config'deki parametrenin adı olacak. Remote Config o anahtara bir metin verirse uygulama
/// onu gösterir; vermezse ya da boşsa buradaki yerel metni (`defaultText`). Anahtarlar
/// Remote Config'in kuralına uyuyor (harf ya da alt çizgiyle başlar; harf, rakam, `_`).
/// Yayından sonra anahtar değiştirilmemeli: uzaktaki metin sessizce eşleşmez olur.
///
/// Metinler kilometre taşlarıyla aynı şeyi söylüyor (`HealthMilestone.all`): 3. günde
/// nikotin atılır, 2. haftada dolaşım düzelir, 1. ayda öksürük azalır.
nonisolated enum RecoveryMessage: String, CaseIterable, Sendable {
    case start = "recovery_message_start"
    case firstDay = "recovery_message_day_1"
    case threeDays = "recovery_message_day_3"
    case oneWeek = "recovery_message_week_1"
    case twoWeeks = "recovery_message_week_2"
    case oneMonth = "recovery_message_month_1"
    case twoMonths = "recovery_message_month_2"
    case finalDays = "recovery_message_final_days"
    case healed = "recovery_message_healed"

    /// Mesajın göründüğü ilk an: bırakmadan bu kadar saniye sonra. Case'ler bu sırayla
    /// dizili (testli); `current(elapsed:)` sıraya güveniyor.
    var startsAfter: TimeInterval {
        let day: TimeInterval = 86_400
        return switch self {
        case .start: 0
        case .firstDay: day
        case .threeDays: 3 * day
        case .oneWeek: 7 * day
        case .twoWeeks: 14 * day
        case .oneMonth: 30 * day
        case .twoMonths: 60 * day
        case .finalDays: 80 * day
        case .healed: LungRecovery.duration
        }
    }

    /// Uygulamanın içindeki metin (String Catalog'da). Remote Config metin vermezse bu.
    var defaultText: LocalizedStringResource {
        switch self {
        case .start:
            "Pofi biraz isli ama üzülme: sigarasız geçen her saat onu temizliyor. Üç ay içinde rengi tamamen geri gelecek."
        case .firstDay:
            "İlk gün tamam! Kanındaki karbonmonoksit azaldı, Pofi’nin rengi açılmaya başladı."
        case .threeDays:
            "Nikotin vücudundan atıldı. Pofi her nefeste biraz daha pembeleşiyor."
        case .oneWeek:
            "Bir hafta oldu! Pofi’nin üstündeki is yavaş yavaş kalkıyor. Böyle devam."
        case .twoWeeks:
            "İki haftadır dumansızsın. Dolaşımın düzeliyor, Pofi daha rahat nefes alıyor."
        case .oneMonth:
            "Bir ay oldu! Öksürüğün azalıyor, Pofi’nin yanakları yeniden pembe."
        case .twoMonths:
            "İki ay! Pofi neredeyse eski hâline döndü. Bu senin emeğin."
        case .finalDays:
            "Son düzlük! Birkaç gün sonra Pofi tamamen iyileşmiş olacak."
        case .healed:
            "Başardın! Pofi’nin rengi tamamen geri geldi. Akciğerlerin de her geçen gün güçleniyor."
        }
    }

    /// Geçen süreye göre mesaj: başlangıcı geçilmiş son aşama.
    static func current(elapsed: TimeInterval) -> RecoveryMessage {
        allCases.last { $0.startsAfter <= elapsed } ?? .start
    }
}

/// Mesaj metinlerinin kaynağı: uzaktan gelen metin varsa o, yoksa yerel metin.
///
/// Bugün `overrides` boş. Faz 15'te Remote Config'den gelen değerler (`[anahtar: metin]`)
/// buraya konacak; pencere değişmeyecek, metni yine `text(for:)`'dan alacak.
nonisolated struct RecoveryMessageCatalog: Sendable, Equatable {
    var overrides: [String: String] = [:]

    func text(for message: RecoveryMessage) -> String {
        if let remote = overrides[message.rawValue]?.trimmingCharacters(in: .whitespacesAndNewlines),
           !remote.isEmpty {
            return remote
        }
        return String(localized: message.defaultText)
    }
}

extension EnvironmentValues {
    /// İsli Pofi'nin mesaj kaynağı. Varsayılanı yalnızca yerel metinler; Faz 15'te
    /// `RootView` Remote Config'li olanı koyacak: `.environment(\.recoveryMessages, catalog)`.
    @Entry var recoveryMessages = RecoveryMessageCatalog()
}
