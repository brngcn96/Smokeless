//
//  CravingAggregator.swift
//  Smokeless
//

import Foundation

/// Grafiklere girecek sadeleştirilmiş kayıt.
///
/// Neden `CravingLog` yerine bu: `@Model` sınıfları bir `ModelContext`'e bağlı ve
/// `Sendable` değil. Hesaplama katmanının veritabanını tanımaması gerekiyor —
/// `QuitCalculator`'daki aynı gerekçe.
nonisolated struct CravingPoint: Sendable, Equatable {
    let date: Date
    let trigger: CravingTrigger
    let resisted: Bool
    let intensity: Int
}

/// Bir günün özeti.
nonisolated struct DailyTally: Identifiable, Sendable, Equatable {
    var id: Date { day }
    let day: Date
    let resisted: Int
    let smoked: Int

    var total: Int { resisted + smoked }
}

/// Bir tetikleyicinin toplamı.
nonisolated struct TriggerTally: Identifiable, Sendable, Equatable {
    var id: CravingTrigger { trigger }
    let trigger: CravingTrigger
    let count: Int
}

/// Kayıtları grafiğe hazır özetlere dönüştürür. Saf fonksiyonlar — `Calendar` ve
/// `now` dışarıdan geliyor, böylece test edilebiliyor.
nonisolated enum CravingAggregator {

    static func filter(
        _ points: [CravingPoint],
        lastDays days: Int?,
        endingAt now: Date,
        calendar: Calendar = .current
    ) -> [CravingPoint] {
        guard let days else { return points }
        let cutoff = calendar.date(byAdding: .day, value: -days, to: calendar.startOfDay(for: now))
        guard let cutoff else { return points }
        return points.filter { $0.date >= cutoff }
    }
    
    /// Son `days` günün günlük dökümü.
    ///
    /// **Boş günler de dönüyor.** Grafikte 7 günün hepsi görünmeli; kayıt olmayan
    /// günü atlarsak eksen sıçrar ve "o gün hiç istek olmadı" bilgisi kaybolur.
    static func dailyTallies(
        from points: [CravingPoint],
        days: Int,
        endingAt now: Date,
        calendar: Calendar = .current
    ) -> [DailyTally] {
        guard days > 0 else { return [] }

        let today = calendar.startOfDay(for: now)
        let window: [Date] = (0..<days)
            .compactMap { calendar.date(byAdding: .day, value: -$0, to: today) }
            .reversed()

        var grouped: [Date: (resisted: Int, smoked: Int)] = [:]
        for point in points {
            let day = calendar.startOfDay(for: point.date)
            var entry = grouped[day] ?? (0, 0)
            if point.resisted { entry.resisted += 1 } else { entry.smoked += 1 }
            grouped[day] = entry
        }

        return window.map { day in
            let entry = grouped[day] ?? (0, 0)
            return DailyTally(day: day, resisted: entry.resisted, smoked: entry.smoked)
        }
    }

    /// Tetikleyici dağılımı, çoktan aza sıralı. Hiç görülmeyen tetikleyiciler yok.
    static func triggerTallies(from points: [CravingPoint]) -> [TriggerTally] {
        let counts = Dictionary(grouping: points, by: \.trigger).mapValues(\.count)

        return counts
            .map { TriggerTally(trigger: $0.key, count: $0.value) }
            .sorted { lhs, rhs in
                // Eşitlikte `rawValue`'ya göre — sıralama her çizimde aynı kalsın diye.
                // Kararsız sıralama grafikte çubukların yer değiştirmesine yol açardı.
                //
                // Eskiden `title`'a bakıyordu; `title` `LocalizedStringResource` olunca
                // hem derlenmez oldu (`Comparable` değil) hem de zaten yanlıştı:
                // bu katman `nonisolated` ve saf, `now`'ı nasıl dışarıdan alıyorsa dili
                // de okumamalı. Görünen metne göre sıralamak sonucu cihazın diline
                // bağlardı. `rawValue` dilden bağımsız ve kararlı.
                lhs.count == rhs.count
                    ? lhs.trigger.rawValue < rhs.trigger.rawValue
                    : lhs.count > rhs.count
            }
    }

    /// Direnme oranı (0...1). Kayıt yoksa 0.
    static func resistanceRate(of points: [CravingPoint]) -> Double {
        guard !points.isEmpty else { return 0 }
        return Double(points.count(where: \.resisted)) / Double(points.count)
    }

    /// Ortalama istek şiddeti. Kayıt yoksa 0.
    static func averageIntensity(of points: [CravingPoint]) -> Double {
        guard !points.isEmpty else { return 0 }
        return Double(points.reduce(0) { $0 + $1.intensity }) / Double(points.count)
    }
}
