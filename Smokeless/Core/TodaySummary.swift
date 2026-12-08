//
//  TodaySummary.swift
//  Smokeless
//

import Foundation

/// Bugün ekranının saf kuralları: sayacın parçaları ve kilometre taşlarının hâli.
/// Görünüm yalnızca bunları çizer; kararlar burada ve testli (`TodaySummaryTests`).

/// Geçen süreyi sayaç kartındaki iki satıra böler: büyük "3 gün" ve altındaki
/// "04 sa 12 dk 08 sn".
nonisolated struct ElapsedParts: Equatable, Sendable {
    /// Tam gün sayısı (yuvarlanmaz, aşağı kesilir: 2 gün 23 saat → 2).
    let days: Int
    /// Günden artan saniye, 0 ..< 86 400.
    let remainder: Int

    init(seconds: TimeInterval) {
        let whole = max(0, Int(seconds))
        days = whole / 86_400
        remainder = whole % 86_400
    }

    /// "3 gün" (cihazın dilinde).
    func daysText(locale: Locale = .autoupdatingCurrent) -> String {
        Duration.seconds(days * 86_400).formatted(
            .units(allowed: [.days], width: .wide).locale(locale)
        )
    }

    /// "04 sa 12 dk 08 sn": sıfırlar da görünür, iki haneli; genişlik saniyeden
    /// saniyeye değişmesin.
    func timeText(locale: Locale = .autoupdatingCurrent) -> String {
        Duration.seconds(remainder).formatted(
            .units(
                allowed: [.hours, .minutes, .seconds],
                width: .abbreviated,
                zeroValueUnits: .show(length: 2)
            ).locale(locale)
        )
    }
}

/// Bir kilometre taşının, geçen süreye göre hâli.
nonisolated enum MilestoneState: Equatable, Sendable {
    /// Geçildi.
    case reached
    /// Sıradaki; `progress` önceki taştan bu yana yol (0…1), `remaining` kalan saniye.
    case next(progress: Double, remaining: TimeInterval)
    /// Henüz değil.
    case locked
}

nonisolated extension HealthMilestone {
    /// `elapsed` saniye geçmişken bu taşın hâli. Listede (Tümü) her satır bunu kullanır.
    func state(elapsed: TimeInterval, in all: [HealthMilestone] = HealthMilestone.all) -> MilestoneState {
        if after <= elapsed { return .reached }
        // Sıradaki: geçilmemişlerin ilki.
        guard all.first(where: { $0.after > elapsed }) == self else { return .locked }
        let previous = all.last(where: { $0.after <= elapsed })?.after ?? 0
        let span = after - previous
        let progress = span > 0 ? (elapsed - previous) / span : 0
        return .next(progress: min(max(progress, 0), 1), remaining: after - elapsed)
    }

    /// Bugün kartındaki üç satır: son geçilen, sıradaki ve ondan sonraki.
    ///
    /// Uçlar: daha hiçbir taş geçilmediyse (ilk 20 dakika) sıradaki + iki kilitli;
    /// hepsi geçildiyse son üç taş. Her durumda en çok üç satır, eskiden yeniye.
    static func summary(
        elapsed: TimeInterval,
        in all: [HealthMilestone] = HealthMilestone.all,
        count: Int = 3
    ) -> [(milestone: HealthMilestone, state: MilestoneState)] {
        guard !all.isEmpty else { return [] }
        let nextIndex = all.firstIndex(where: { $0.after > elapsed }) ?? all.endIndex
        // Pencere sıradakinden bir önce başlar; başa ya da sona dayanınca kayar.
        let start = min(max(nextIndex - 1, 0), max(all.count - count, 0))
        let end = min(start + count, all.count)
        return all[start..<end].map { ($0, $0.state(elapsed: elapsed, in: all)) }
    }
}
