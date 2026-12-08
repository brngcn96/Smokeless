//
//  Tone.swift
//  Smokeless
//

import SwiftUI

extension DS {
    /// Bileşenlerin renk tonu: Figma'daki `Tone=` özelliği. Her ton dört rol taşıyor,
    /// hangisinin nerede kullanılacağını bileşen biliyor:
    ///
    /// | Rol | Nerede | Kontrast |
    /// |---|---|---|
    /// | `subtle` | icon tile, rozet, seçili chip ve banner zemini | — |
    /// | `onSubtle` | o zeminlerin üstündeki metin | 4.5:1 |
    /// | `default` | o zeminlerin üstündeki ikon, seçili chip kenarı | 3:1 |
    /// | `vivid` | ilerleme dolgusu | — |
    ///
    /// Figma kuralı: bir ekranda en fazla iki feature rengi.
    nonisolated enum Tone: CaseIterable, Sendable {
        /// Nane — genel ve olumlu ("Direndin").
        case accent
        /// Mandalina — istekler.
        case craving
        /// Güneş — kilometre taşları, uyarı.
        case milestone
        /// Gökyüzü — hava kalitesi, bilgi.
        case air
        /// Leylak — günlük.
        case journal
        /// Gri — nötr: "İçtim", taslak, ayarlar.
        case neutral
        /// Kiraz — yalnızca hata ve geri alınamaz eylem.
        case danger
    }
}

extension DS.Tone {
    var subtle: Color {
        switch self {
        case .accent: .accentSubtle
        case .craving: .featureCravingSubtle
        case .milestone: .featureMilestoneSubtle
        case .air: .featureAirSubtle
        case .journal: .featureJournalSubtle
        case .neutral: .fillSecondary
        case .danger: .statusDangerSubtle
        }
    }

    var onSubtle: Color {
        switch self {
        case .accent: .accentOnSubtle
        case .craving: .featureCravingOnSubtle
        case .milestone: .featureMilestoneOnSubtle
        case .air: .featureAirOnSubtle
        case .journal: .featureJournalOnSubtle
        case .neutral: .labelSecondary
        case .danger: .statusDanger
        }
    }

    var `default`: Color {
        switch self {
        case .accent: .accentDefault
        case .craving: .featureCravingDefault
        case .milestone: .featureMilestoneDefault
        case .air: .featureAirDefault
        case .journal: .featureJournalDefault
        case .neutral: .labelSecondary
        case .danger: .statusDanger
        }
    }

    var vivid: Color {
        switch self {
        case .accent: .accentVivid
        case .craving: .featureCravingVivid
        case .milestone: .featureMilestoneVivid
        case .air: .featureAirVivid
        case .journal: .featureJournalVivid
        case .neutral: .labelTertiary
        case .danger: .statusDanger
        }
    }
}
