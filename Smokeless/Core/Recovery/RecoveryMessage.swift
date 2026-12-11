//
//  RecoveryMessage.swift
//  Smokeless
//

import Foundation
import SwiftUI

/// İsli Pofi'nin penceresindeki motivasyon mesajı (Faz 11 Parça 5–6). Her kilometre taşının
/// (`HealthMilestone.all`) bir mesajı var; ilk taştan önce `start`.
///
/// **Firebase'e hazır:** ham değer (ör. `recovery_message_day_1`) Faz 15'te Remote
/// Config'deki parametrenin adı olacak. Remote Config o anahtara bir metin verirse uygulama
/// onu gösterir; vermezse ya da boşsa buradaki yerel metni (`defaultText`). Anahtarlar
/// Remote Config'in kuralına uyuyor (harf ya da alt çizgiyle başlar; harf, rakam, `_`).
/// Yayından sonra anahtar değiştirilmemeli: uzaktaki metin sessizce eşleşmez olur.
///
/// Metinler taşın kendi kazanımını söylüyor ve Pofi'nin rengini ona bağlıyor. Süre vaat
/// etmiyor ("üç ayda iyileşir" gibi): Pofi'nin her adımı bir taş.
nonisolated enum RecoveryMessage: String, CaseIterable, Sendable {
    case start = "recovery_message_start"
    case minutes20 = "recovery_message_minutes_20"
    case hours8 = "recovery_message_hours_8"
    case day1 = "recovery_message_day_1"
    case days2 = "recovery_message_days_2"
    case days3 = "recovery_message_days_3"
    case weeks2 = "recovery_message_weeks_2"
    case month1 = "recovery_message_month_1"
    case months3 = "recovery_message_months_3"
    case year1 = "recovery_message_year_1"
    case years5 = "recovery_message_years_5"
    case years10 = "recovery_message_years_10"

    /// Son mesaj: bütün taşlar geçildi, Pofi yeniden pembe.
    static let healed = RecoveryMessage.years10

    /// Mesajı açan kilometre taşının kimliği (`HealthMilestone.id`); `start` için yok.
    /// Taş eklenirse buraya da bir mesaj eklenmeli (test kontrol ediyor).
    var milestoneID: Int? {
        switch self {
        case .start: nil
        case .minutes20: 0
        case .hours8: 1
        case .day1: 2
        case .days2: 3
        case .days3: 4
        case .weeks2: 5
        case .month1: 6
        case .months3: 7
        case .year1: 8
        case .years5: 9
        case .years10: 10
        }
    }

    var defaultText: LocalizedStringResource {
        switch self {
        case .start:
            "Pofi biraz isli ama üzülme: geçtiğin her kilometre taşında rengi biraz daha açılacak. İlk taş 20 dakika sonra."
        case .minutes20:
            "İlk kilometre taşı geride! Nabzın normale döndü, Pofi de ilk kez biraz renklendi."
        case .hours8:
            "Kanındaki karbonmonoksit yarıya indi. Pofi daha rahat nefes alıyor; rengi bir ton daha açıldı."
        case .day1:
            "Tam bir gün sigarasız! Kalbin rahatlamaya başladı, Pofi’nin isi de siliniyor."
        case .days2:
            "Tatlar ve kokular geri geliyor. Pofi pembeleşmeye devam ediyor; böyle devam!"
        case .days3:
            "Nikotin vücudundan tamamen atıldı. En zor günleri geride bırakıyorsun, Pofi bunu rengiyle gösteriyor."
        case .weeks2:
            "İki hafta! Nefesin derinleşti, Pofi’nin rengi gözle görülür biçimde açıldı."
        case .month1:
            "Bir ay sigarasız. Öksürük azalıyor; Pofi her taşta seninle birlikte güçleniyor."
        case .months3:
            "Akciğerlerin belirgin şekilde güçlendi. Pofi’nin isinden geriye çok az şey kaldı."
        case .year1:
            "Bir yıl! Kalp hastalığı riskin yarıya indi. Pofi neredeyse eski rengine kavuştu."
        case .years5:
            "Beş yıl sigarasız. Pofi’nin son isleri de siliniyor; bir taş kaldı."
        case .years10:
            "Başardın! Pofi bütün isinden arındı ve pembe rengine kavuştu. Bu senin eserin."
        }
    }

    /// Son geçilen taşın mesajı; taş yoksa `start`.
    static func current(milestoneID: Int?) -> RecoveryMessage {
        guard let milestoneID else { return .start }
        return allCases.first { $0.milestoneID == milestoneID } ?? .start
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
