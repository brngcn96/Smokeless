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


/// Pofi'nin iyileşmesi: bırakma anında sigara geçmişine göre isli; her kilometre taşında
/// (`HealthMilestone.all`) rengi bir adım açılıyor, son taşta yeniden pembe.
///
/// Süreye değil taşlara bağlı: Pofi'nin her renk adımı Bugün'deki kilometre taşları
/// kartında, bildirimde ve pencerede aynı anda görünen bir olay. Taşlar başta sık
/// (20 dakika, 8 saat, 1 gün…), sonra seyrek; ilk günlerin hızlı toparlanması kendiliğinden.
///
/// `QuitCalculator` gibi saf bir değer tipi: tarih dışarıdan geliyor (`now`), ekranı ve
/// veritabanını tanımıyor. Yüzen butonun ve pencerenin gösterdiği her sayı buradan.
nonisolated struct LungRecovery: Sendable, Equatable {
    let history: SmokingHistory
    let quitDate: Date

    /// Bırakmadan beri geçen süre; bırakma zamanı gelecekteyse 0.
    func elapsed(at now: Date) -> TimeInterval {
        max(0, now.timeIntervalSince(quitDate))
    }

    /// Geçilen kilometre taşı sayısı (0…`HealthMilestone.all.count`).
    func reachedCount(at now: Date) -> Int {
        let elapsed = elapsed(at: now)
        return HealthMilestone.all.count { $0.after <= elapsed }
    }

    /// En son geçilen taş; ilk taştan önce yok.
    func latestMilestone(at now: Date) -> HealthMilestone? {
        let elapsed = elapsed(at: now)
        return HealthMilestone.all.last { $0.after <= elapsed }
    }

    /// Pofi'yi bir adım daha açacak taş; hepsi geçildiyse yok.
    func nextMilestone(at now: Date) -> HealthMilestone? {
        let elapsed = elapsed(at: now)
        return HealthMilestone.all.first { $0.after > elapsed }
    }

    /// 0…1, adım adım: geçilen taşların payı.
    func progress(at now: Date) -> Double {
        Double(reachedCount(at: now)) / Double(HealthMilestone.all.count)
    }

    /// 0…1: Pofi'nin o anki isi. Başta `initialSoot`, her taşta eşit bir adım azalıyor.
    func soot(at now: Date) -> Double {
        history.initialSoot * (1 - progress(at: now))
    }

    func isHealed(at now: Date) -> Bool {
        reachedCount(at: now) == HealthMilestone.all.count
    }

    /// Pencerede gösterilecek mesaj: son geçilen taşınki.
    func message(at now: Date) -> RecoveryMessage {
        RecoveryMessage.current(milestoneID: latestMilestone(at: now)?.id)
    }

    /// Butondaki nokta: o anki mesaj henüz açılmadı mı? `seenKey`, pencere en son
    /// açıldığında gösterilen mesajın anahtarı. Yeni taşta anahtar değişiyor, nokta
    /// kendiliğinden geri geliyor.
    func hasNewMessage(at now: Date, seenKey: String) -> Bool {
        message(at: now).rawValue != seenKey
    }

    /// Pencere hiç açılmadı: ilk açılışta buton kullanıcıyı çağırıyor ("Pofi’ye dokun").
    func needsIntro(seenKey: String) -> Bool {
        seenKey.isEmpty
    }

    /// Bugün'e gelince pencere kendiliğinden açılsın mı? Yeni bir taş geçildiyse ve
    /// görülmediyse. İlk tanışma butona dokunarak oluyor; o zamana kadar (ve taş yokken,
    /// `start`) yalnızca buton dikkat çekiyor.
    func opensAutomatically(at now: Date, seenKey: String) -> Bool {
        !needsIntro(seenKey: seenKey)
            && message(at: now) != .start
            && hasNewMessage(at: now, seenKey: seenKey)
    }

    /// Bütün taşlar geçilip son mesaj da görülünce buton işini bitirmiş oluyor. Bırakma
    /// tarihi değişirse (yeniden başlama) iyileşme baştan, buton geri geliyor.
    func showsButton(at now: Date, seenKey: String) -> Bool {
        !(isHealed(at: now) && seenKey == RecoveryMessage.healed.rawValue)
    }
}
