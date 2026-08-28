//
//  QuitCalculator.swift
//  Smokeless
//

import Foundation

/// Bırakma istatistiklerini hesaplayan saf değer tipi.
///
/// Bilinçli olarak `import SwiftUI` yok ve `@Model` değil: bu tip ne ekranı ne de
/// veritabanını tanıyor. Girdi alıp çıktı veren bir fonksiyon topluluğu.
///
/// Kazancı üç yönlü:
///   • **Test edilebilir** — simülatör, container, view kurmadan doğrudan çağrılıyor
///   • **Yeniden kullanılabilir** — Faz 7'de widget aynı hesabı kullanacak
///   • **Öngörülebilir** — `now` parametre olarak dışarıdan geliyor, `Date()`
///     çağırmıyoruz. Böylece "3 gün sonra ne gösterir?" sorusunu test edebiliyoruz.
nonisolated struct QuitCalculator: Sendable, Equatable {

    let quitDate: Date
    let cigarettesPerDay: Int
    let cigarettesPerPack: Int
    let pricePerPack: Double

    init(
        quitDate: Date,
        cigarettesPerDay: Int,
        cigarettesPerPack: Int,
        pricePerPack: Double
    ) {
        self.quitDate = quitDate
        self.cigarettesPerDay = max(0, cigarettesPerDay)
        self.cigarettesPerPack = max(1, cigarettesPerPack)   // sıfıra bölmeyi engelle
        self.pricePerPack = max(0, pricePerPack)
    }

    // MARK: - Temel hesaplar

    /// Bırakma anından `now`'a kadar geçen süre. Gelecek bir tarih girilirse 0.
    func elapsed(at now: Date) -> TimeInterval {
        max(0, now.timeIntervalSince(quitDate))
    }

    /// İçilmeyen sigara sayısı.
    func cigarettesAvoided(at now: Date) -> Int {
        let days = elapsed(at: now) / 86_400
        return Int(days * Double(cigarettesPerDay))
    }

    /// Biriken para.
    func moneySaved(at now: Date) -> Double {
        let packs = Double(cigarettesAvoided(at: now)) / Double(cigarettesPerPack)
        return packs * pricePerPack
    }

    /// Günlük maliyet — `SettingsView`'daki öngörü de bunu kullanabilir.
    var dailyCost: Double {
        Double(cigarettesPerDay) / Double(cigarettesPerPack) * pricePerPack
    }

    // MARK: - Kilometre taşları

    /// Geçilmiş kilometre taşları.
    func reachedMilestones(at now: Date) -> [HealthMilestone] {
        let seconds = elapsed(at: now)
        return HealthMilestone.all.filter { $0.after <= seconds }
    }

    /// Sıradaki kilometre taşı. Hepsi geçilmişse `nil`.
    func nextMilestone(at now: Date) -> HealthMilestone? {
        let seconds = elapsed(at: now)
        return HealthMilestone.all.first { $0.after > seconds }
    }

    /// Sıradaki taşa ilerleme oranı (0...1). Hepsi geçilmişse 1.
    func progressToNextMilestone(at now: Date) -> Double {
        let seconds = elapsed(at: now)
        guard let next = nextMilestone(at: now) else { return 1 }

        let previous = HealthMilestone.all
            .last { $0.after <= seconds }?
            .after ?? 0

        let span = next.after - previous
        guard span > 0 else { return 1 }
        return min(1, max(0, (seconds - previous) / span))
    }
}

// MARK: - Kilometre taşı modeli

/// Sigarayı bıraktıktan sonra vücutta olan değişimler.
///
/// SwiftData modeli değil — bu veri kullanıcıya ait değil, uygulamanın sabiti.
/// Veritabanında saklamanın anlamı yok.
nonisolated struct HealthMilestone: Identifiable, Hashable, Sendable {
    let id: Int
    let title: String
    let detail: String
    /// Bırakma anından itibaren kaç saniye sonra gerçekleşiyor.
    let after: TimeInterval

    static let all: [HealthMilestone] = [
        .init(id: 0, title: "20 dakika", detail: "Nabız ve tansiyon normale döner", after: 20 * 60),
        .init(id: 1, title: "8 saat", detail: "Kandaki karbonmonoksit yarıya iner", after: 8 * 3_600),
        .init(id: 2, title: "24 saat", detail: "Kalp krizi riski düşmeye başlar", after: 86_400),
        .init(id: 3, title: "48 saat", detail: "Tat ve koku duyusu keskinleşir", after: 2 * 86_400),
        .init(id: 4, title: "3 gün", detail: "Nikotin vücuttan tamamen atılır", after: 3 * 86_400),
        .init(id: 5, title: "2 hafta", detail: "Dolaşım ve akciğer kapasitesi düzelir", after: 14 * 86_400),
        .init(id: 6, title: "1 ay", detail: "Öksürük ve nefes darlığı azalır", after: 30 * 86_400),
        .init(id: 7, title: "3 ay", detail: "Akciğer fonksiyonu belirgin şekilde artar", after: 90 * 86_400),
        .init(id: 8, title: "1 yıl", detail: "Kalp hastalığı riski yarıya iner", after: 365 * 86_400),
        .init(id: 9, title: "5 yıl", detail: "Felç riski içmeyen seviyesine yaklaşır", after: 5 * 365 * 86_400),
        .init(id: 10, title: "10 yıl", detail: "Akciğer kanseri riski yarıya iner", after: 10 * 365 * 86_400)
    ]
}

// MARK: - Süre biçimlendirme

/// Geçen süreyi okunur metne çeviren yardımcı.
///
/// Neden `Duration.formatted(.units(...))` kullanmıyoruz: o API uygulamanın diline
/// göre üretiyor ve projede henüz Türkçe yerelleştirme yok — "12 days" yazardı.
/// Arayüzün geri kalanı Türkçe olduğu için tutarlılık adına elle yazıyoruz.
/// **Faz 6'da String Catalog gelince buranın yerini sistem biçimlendirmesi alacak.**
nonisolated enum ElapsedFormatter {

    /// En anlamlı iki birimi gösterir: "12 gün 4 saat", "3 saat 20 dakika", "45 saniye".
    static func string(from interval: TimeInterval) -> String {
        let total = Int(max(0, interval))

        let days = total / 86_400
        let hours = (total % 86_400) / 3_600
        let minutes = (total % 3_600) / 60
        let seconds = total % 60

        let parts: [(value: Int, unit: String)] = [
            (days, "gün"), (hours, "saat"), (minutes, "dakika"), (seconds, "saniye")
        ]

        // İlk sıfır olmayan birimden başlayıp en fazla iki birim al.
        guard let start = parts.firstIndex(where: { $0.value > 0 }) else {
            return "0 saniye"
        }

        return parts[start...]
            .prefix(2)
            .filter { $0.value > 0 }
            .map { "\($0.value) \($0.unit)" }
            .joined(separator: " ")
    }
}
