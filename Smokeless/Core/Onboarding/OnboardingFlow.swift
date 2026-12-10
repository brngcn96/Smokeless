//
//  OnboardingFlow.swift
//  Smokeless
//

import Foundation
import SwiftData

// MARK: - Aşamalar

/// Tanıtım slaytları, sırayla. Kaydırılarak gezilir (`TabView` `.page`).
nonisolated enum IntroPage: Int, CaseIterable, Identifiable, Sendable {
    /// Sayaç ve kilometre taşları.
    case counter
    /// İstek günlüğü.
    case journal
    /// İstatistikler.
    case insights
    /// Hava kalitesi.
    case airQuality

    var id: Int { rawValue }
}

/// İlk kurulum adımları, sırayla. Kaydırılmaz, "İleri" ile geçilir: tarih seçici ve
/// stepper'lar yatay sayfa kaydırmasıyla çakışmasın.
nonisolated enum SetupStep: Int, CaseIterable, Sendable {
    case quitDate
    case habit
    /// Ne zamandır içiyordu: isli Pofi'nin başlangıç rengi (Faz 11 Parça 5).
    case smokingHistory
    case photo
    case notifications

    /// Ekranda "Adım 2 / 4" diye gösterilen sıra (1'den başlar).
    var number: Int { rawValue + 1 }
}

/// Tanıtım akışının bir anı: ya bir slayt ya bir kurulum adımı.
///
/// Akışın bütün kuralı (sıra, ileri, geri, atla) burada, view'dan bağımsız ve testli.
/// View yalnızca "şu an hangi aşamadayım?" sorusunun cevabını çiziyor.
nonisolated enum OnboardingStage: Hashable, Sendable {
    case intro(IntroPage)
    case setup(SetupStep)

    /// Bütün aşamalar, gösterilme sırasıyla: önce slaytlar, sonra kurulum.
    static let all: [OnboardingStage] =
        IntroPage.allCases.map(OnboardingStage.intro) + SetupStep.allCases.map(OnboardingStage.setup)

    static var first: OnboardingStage { all[0] }

    /// Sonraki aşama. Son adımdaysa `nil`: akış biter.
    var next: OnboardingStage? { neighbor(offset: 1) }

    /// Önceki aşama. İlk slayttaysa `nil`. Kurulumun ilk adımından geri gelince son slayt.
    var previous: OnboardingStage? { neighbor(offset: -1) }

    /// "Atla": slaytlardan kurulumun ilk adımına, kurulumda bir sonraki adıma (son
    /// adımda `nil`, akış biter). Atlanan kurulum adımının değeri değişmez.
    var skipped: OnboardingStage? {
        switch self {
        case .intro: .setup(SetupStep.allCases[0])
        case .setup: next
        }
    }

    var isIntro: Bool {
        if case .intro = self { true } else { false }
    }

    private func neighbor(offset: Int) -> OnboardingStage? {
        guard let index = Self.all.firstIndex(of: self) else { return nil }
        let target = index + offset
        return Self.all.indices.contains(target) ? Self.all[target] : nil
    }
}

// MARK: - İlk açılış kuralı

/// Tanıtım kime gösterilir?
///
/// Bayrak (`StorageKey.onboardingCompleted`) yeni kurulumda yazılmamış. Faz 11'den
/// önceki bir sürümü kullanan kişi güncelleme yaptığında da yazılmamış: anahtar o
/// sürümde hiç yoktu. Onun veritabanında denemesi ve kayıtları var; ona tanıtım ve
/// kurulum göstermek, girdiği değerleri yeniden sormak olur. Kural: anahtar hiç
/// yazılmamışsa karar veriden çıkıyor, yazılmışsa yazılan geçerli.
///
/// Kararın bir kez verilmesi önemli. Yeni kullanıcıda Bugün ekranı (tanıtımın
/// altında) hemen bir deneme açıyor. Tanıtım yarıda kalıp uygulama kapanırsa o
/// deneme kaydedilmiş oluyor; her açılışta veriye baksaydık sonraki açılışta
/// "eski kullanıcı" sayılır, tanıtımı bir daha görmezdi.
nonisolated enum OnboardingGate {
    /// - Parameter storedFlag: Anahtardaki değer; anahtar hiç yazılmamışsa `nil`.
    static func isCompleted(storedFlag: Bool?, hasExistingData: Bool) -> Bool {
        storedFlag ?? hasExistingData
    }
}

extension OnboardingGate {
    /// Uygulama her açılışta, view'lar kurulmadan önce çağrılıyor
    /// (`SmokelessApp.init`). Anahtar hiç yazılmamışsa kararı yazar: veritabanında
    /// deneme ya da kayıt varsa açık, yoksa kapalı. Anahtar yazılmışsa dokunmaz.
    ///
    /// Neden view'larda değil de burada: Bugün ekranı ilk açılışta hemen bir deneme
    /// oluşturuyor (`QuitAttempt.activeOrNew`). Karar ondan sonra verilseydi yeni
    /// kullanıcı da "verisi olan" sayılır, tanıtımı hiç görmezdi.
    static func markExistingUser(in context: ModelContext, defaults: UserDefaults = .standard) {
        // `bool(forKey:)` yazılmamış anahtarda da `false` döner; "henüz karar yok"u
        // ayırmak için `object(forKey:)`.
        let storedFlag = defaults.object(forKey: StorageKey.onboardingCompleted) as? Bool
        guard storedFlag == nil else { return }
        let attempts = (try? context.fetchCount(FetchDescriptor<QuitAttempt>())) ?? 0
        let logs = (try? context.fetchCount(FetchDescriptor<CravingLog>())) ?? 0
        let completed = isCompleted(storedFlag: nil, hasExistingData: attempts + logs > 0)
        defaults.set(completed, forKey: StorageKey.onboardingCompleted)
    }
}

// MARK: - Kurulum taslağı

/// Kurulum adımlarında girilen değerler, akış bitene kadar burada bekliyor.
///
/// `CravingDraft` ile aynı fikir: alan başına ayrı `@State` yerine tek bir değer.
/// Fark şu: yalnızca kullanıcının "İleri" ile **onayladığı** adımlar yazılıyor.
/// "Atla" denen adımın değeri dokunulmadan kalıyor. Yeni kurulumda bu varsayılan
/// değer, Debug'da "Tanıtımı yeniden göster"de kullanıcının mevcut ayarı.
///
/// Fotoğraf ve bildirim adımları taslakta yok: ikisi de anında uygulanan birer eylem
/// (fotoğraf seçmek, izin istemek).
struct OnboardingDraft: Equatable {
    var quitDate: Date
    var cigarettesPerDay: Int
    var cigarettesPerPack: Int
    var pricePerPack: Double
    var smokingHistory: SmokingHistory

    /// "İleri" ile geçilen adımlar.
    private(set) var confirmed: Set<SetupStep> = []

    init(
        quitDate: Date,
        cigarettesPerDay: Int = StorageDefault.cigarettesPerDay,
        cigarettesPerPack: Int = StorageDefault.cigarettesPerPack,
        pricePerPack: Double = StorageDefault.pricePerPack,
        smokingHistory: SmokingHistory = StorageDefault.smokingHistory
    ) {
        self.quitDate = quitDate
        self.cigarettesPerDay = cigarettesPerDay
        self.cigarettesPerPack = cigarettesPerPack
        self.pricePerPack = pricePerPack
        self.smokingHistory = smokingHistory
    }

    /// Kayıtlı değerlerden başlayan taslak; kayıt yoksa varsayılanlar.
    static func current(quitDate: Date, defaults: UserDefaults = .standard) -> OnboardingDraft {
        OnboardingDraft(
            quitDate: quitDate,
            cigarettesPerDay: defaults.object(forKey: StorageKey.cigarettesPerDay) as? Int
                ?? StorageDefault.cigarettesPerDay,
            cigarettesPerPack: defaults.object(forKey: StorageKey.cigarettesPerPack) as? Int
                ?? StorageDefault.cigarettesPerPack,
            pricePerPack: defaults.object(forKey: StorageKey.pricePerPack) as? Double
                ?? StorageDefault.pricePerPack,
            // `@AppStorage` enum'u ham değeriyle (`String`) saklıyor; okurken geri çeviriyoruz.
            smokingHistory: defaults.string(forKey: StorageKey.smokingHistory)
                .flatMap(SmokingHistory.init(rawValue:)) ?? StorageDefault.smokingHistory
        )
    }

    mutating func confirm(_ step: SetupStep) {
        confirmed.insert(step)
    }

    /// Onaylanan adımların değerlerini kalıcı yerlerine yazar: bırakma zamanı denemeye,
    /// alışkanlık ve sigara geçmişi `UserDefaults`'a (Ayarlar'daki `@AppStorage`'larla aynı
    /// anahtarlar).
    func apply(to defaults: UserDefaults = .standard, attempt: QuitAttempt) {
        if confirmed.contains(.quitDate) {
            attempt.startDate = quitDate
        }
        if confirmed.contains(.habit) {
            defaults.set(cigarettesPerDay, forKey: StorageKey.cigarettesPerDay)
            defaults.set(cigarettesPerPack, forKey: StorageKey.cigarettesPerPack)
            defaults.set(pricePerPack, forKey: StorageKey.pricePerPack)
        }
        if confirmed.contains(.smokingHistory) {
            defaults.set(smokingHistory.rawValue, forKey: StorageKey.smokingHistory)
        }
    }

    /// Bu alışkanlığın bir yıllık maliyeti: bırakınca biriken para. Ayarlar'daki
    /// "Kazancın" bölümüyle aynı hesap.
    var yearlySaving: Double {
        guard cigarettesPerPack > 0 else { return 0 }
        return Double(cigarettesPerDay) / Double(cigarettesPerPack) * pricePerPack * 365.25
    }
}
