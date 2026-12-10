//
//  LungRecovery.swift
//  Smokeless
//

import Foundation

/// Kullanıcı ne zamandır sigara içiyordu? Kurulumda radio butonlarla soruluyor, Ayarlar'dan
/// değişiyor (Faz 11 Parça 5). Pofi'nin bırakma anındaki isini belirliyor.
///
/// Ham değer `UserDefaults`'a yazılıyor (`@AppStorage` `RawRepresentable` tipi doğrudan
/// saklıyor). Ham değerler bu yüzden elle verildi: case'in adı değişse de kayıtlı değer
/// bozulmasın. Yayından sonra değiştirilmemeli.
nonisolated enum SmokingHistory: String, CaseIterable, Identifiable, Sendable {
    case oneYear = "oneYear"
    case fiveYears = "fiveYears"
    case tenPlusYears = "tenPlusYears"

    var id: Self { self }

    var title: LocalizedStringResource {
        switch self {
        case .oneYear: "1 yıl"
        case .fiveYears: "5 yıl"
        case .tenPlusYears: "10+ yıl"
        }
    }

    /// Bırakma anında Pofi'nin isi: 0 bugünkü pembe, 1 en koyu.
    var initialSoot: Double {
        switch self {
        case .oneYear: 0.45
        case .fiveYears: 0.75
        case .tenPlusYears: 1
        }
    }
}

/// Pofi'nin iyileşmesi: bırakma anında sigara geçmişine göre isli, 3 ayda yeniden pembe.
///
/// `QuitCalculator` gibi saf bir değer tipi: tarih dışarıdan geliyor (`now`), ekranı ve
/// veritabanını tanımıyor. Yüzen butonun ve pencerenin gösterdiği her sayı buradan.
nonisolated struct LungRecovery: Sendable, Equatable {
    /// İyileşmenin sürdüğü zaman: 90 gün.
    static let duration: TimeInterval = 90 * 86_400

    let history: SmokingHistory
    let quitDate: Date

    /// Bırakmadan beri geçen süre. Gelecekteki bir bırakma tarihinde 0.
    func elapsed(at now: Date) -> TimeInterval {
        max(0, now.timeIntervalSince(quitDate))
    }

    /// İyileşme, 0…1. Başta hızlı, sonra yavaşlayan bir eğri: `1 − (1 − t)²`. İlk günlerin
    /// emeği renkte hemen görünsün; akciğerde de en hızlı değişim ilk haftalarda.
    /// 1. ayda %55, 2. ayda %88, 90. günde %100.
    func progress(at now: Date) -> Double {
        let t = min(elapsed(at: now) / Self.duration, 1)
        return 1 - (1 - t) * (1 - t)
    }

    /// Pofi'nin şu anki isi: başlangıç isinden 0'a, iyileşmeyle aynı eğride.
    func soot(at now: Date) -> Double {
        history.initialSoot * (1 - progress(at: now))
    }

    func isHealed(at now: Date) -> Bool {
        elapsed(at: now) >= Self.duration
    }

    /// Tam iyileşmeye kalan gün, yukarı yuvarlanmış: 89,5. günde hâlâ "1 gün". İyileşince 0.
    func daysLeft(at now: Date) -> Int {
        let remaining = Self.duration - elapsed(at: now)
        return remaining > 0 ? Int((remaining / 86_400).rounded(.up)) : 0
    }

    /// Bu anın mesajı.
    func message(at now: Date) -> RecoveryMessage {
        RecoveryMessage.current(elapsed: elapsed(at: now))
    }

    /// Butondaki "yeni" işareti: şu anki mesaj henüz açılıp görülmedi.
    /// - Parameter seenKey: Son açılan mesajın anahtarı; hiç açılmadıysa boş.
    func hasNewMessage(at now: Date, seenKey: String) -> Bool {
        message(at: now).rawValue != seenKey
    }

    /// Buton görünüyor mu? İyileşme bitip "Başardın" mesajı görülünce kalkıyor. Bırakma
    /// zamanı sonradan değişirse (yeniden başlama) iyileşme de baştan başlıyor; buton döner.
    func showsButton(at now: Date, seenKey: String) -> Bool {
        !(isHealed(at: now) && seenKey == RecoveryMessage.healed.rawValue)
    }
}
