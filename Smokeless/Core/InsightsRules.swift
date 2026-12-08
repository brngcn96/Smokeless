//
//  InsightsRules.swift
//  Smokeless
//

import Foundation

/// İstatistik ve Hava kalitesi ekranlarının saf kuralları. Testli (`InsightsRulesTests`).

nonisolated enum ChartSelection {
    /// Parmağın altındaki tarihi, grafikteki günlerden birine oturtur.
    ///
    /// `chartXSelection` ham bir tarih veriyor (çubuğun ortasında 14:37 gibi); biz o
    /// günün başını istiyoruz. Grafikte olmayan bir güne (eksenin kenarı) denk
    /// geliyorsa `nil`: seçim yok.
    static func day(
        for raw: Date?,
        in days: [Date],
        calendar: Calendar = .current
    ) -> Date? {
        guard let raw else { return nil }
        let start = calendar.startOfDay(for: raw)
        return days.contains(start) ? start : nil
    }
}

/// Grafikte parmak kalkınca da seçili kalan gün.
///
/// `chartXSelection` parmak kalkınca değeri `nil`'e çekiyor; tek dokunuş bu yüzden
/// hiçbir şey göstermezdi. Kural: her hareketin **ilk** değeri karar verir — başka
/// bir güne dokunduysan o gün seçilir, seçili güne dokunduysan seçim kalkar ve o
/// hareket boyunca kalkık kalır. Sürüklerken seçim parmağı izler.
nonisolated struct PinnedSelection: Equatable {
    private(set) var day: Date?
    private var clearedThisGesture = false

    /// - Parameters:
    ///   - old: `chartXSelection`'ın önceki ham değeri (`nil` → hareket yeni başlıyor).
    ///   - new: yeni ham değer (`nil` → parmak kalktı).
    ///   - snapped: `new`'in oturduğu gün (`ChartSelection.day`), grafiğin dışındaysa `nil`.
    mutating func update(old: Date?, new: Date?, snapped: Date?) {
        guard new != nil else {
            clearedThisGesture = false
            return
        }
        if old == nil {
            if snapped == day {
                day = nil
                clearedThisGesture = true
            } else if let snapped {
                day = snapped
            }
        } else if !clearedThisGesture, let snapped {
            day = snapped
        }
    }

    mutating func clear() {
        day = nil
        clearedThisGesture = false
    }
}

extension AirQualityBand {
    /// Bandın tonu: iyi → nane, makul → gökyüzü, orta → güneş, kötü → mandalina,
    /// çok kötü ve üstü → kiraz. Renk tek başına anlam taşımıyor; yanında hep bandın
    /// adı yazıyor.
    nonisolated var tone: DS.Tone {
        switch self {
        case .good: .accent
        case .fair: .air
        case .moderate: .milestone
        case .poor: .craving
        case .veryPoor, .extremelyPoor: .danger
        }
    }
}
