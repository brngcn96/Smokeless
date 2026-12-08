//
//  MilestoneCelebration.swift
//  Smokeless
//

import Foundation

/// "Hangi taş, hangi bırakma için kutlandı" kaydı.
///
/// `@AppStorage` yalnızca birkaç temel tipi saklayabiliyor; `RawRepresentable` ve
/// ham değeri `String` olan tipler de bu listede. Kaydı tek bir metne
/// (`"786574800|4"`) çevirip geri okuyabildiğimiz için `@AppStorage` onu doğrudan
/// saklıyor, iki ayrı anahtar tutup senkron kalmalarını dert etmiyoruz.
nonisolated struct CelebrationRecord: Equatable, Sendable, RawRepresentable {
    /// Bırakma anı, referans tarihinden saniye (tam sayı: kayan nokta
    /// karşılaştırması yüzünden aynı tarih "farklı" görünmesin).
    let quitDate: Int
    let milestoneID: Int

    init(quitDate: Date, milestoneID: Int) {
        self.quitDate = Self.seconds(quitDate)
        self.milestoneID = milestoneID
    }

    init?(rawValue: String) {
        let parts = rawValue.split(separator: "|")
        guard parts.count == 2, let quit = Int(parts[0]), let id = Int(parts[1]) else { return nil }
        self.quitDate = quit
        self.milestoneID = id
    }

    var rawValue: String { "\(quitDate)|\(milestoneID)" }

    func matches(quitDate date: Date) -> Bool {
        quitDate == Self.seconds(date)
    }

    private static func seconds(_ date: Date) -> Int {
        Int(date.timeIntervalSinceReferenceDate.rounded())
    }
}

/// Kutlama kuralı: **en son geçilen** taş, bu bırakma için henüz kutlanmadıysa kutlanır.
///
/// - Uygulamayı günlerce açmayan kullanıcı arada üç taş geçtiyse yalnızca sonuncusu
///   kutlanır; arka arkaya üç kart göstermek kutlamayı ucuzlatırdı.
/// - Bırakma tarihi değişirse (yeniden başlama, ayarları sıfırlama) eski kayıt geçersiz:
///   taşlar yeni deneme için yeniden kutlanır.
nonisolated enum MilestoneCelebration {

    static func pending(
        elapsed: TimeInterval,
        quitDate: Date,
        record: CelebrationRecord?
    ) -> HealthMilestone? {
        guard let latest = HealthMilestone.all.last(where: { $0.after <= elapsed }) else { return nil }
        if let record, record.matches(quitDate: quitDate), record.milestoneID >= latest.id {
            return nil
        }
        return latest
    }
}
