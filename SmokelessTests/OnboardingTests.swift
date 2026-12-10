//
//  OnboardingTests.swift
//  SmokelessTests
//

import Testing
import Foundation
import SwiftData
@testable import Smokeless

/// Faz 11: tanıtım akışının sırası, "Atla" ve "Geri" kuralları, kime gösterileceği
/// ve kurulum taslağının yalnızca onaylanan adımları yazması.
@MainActor
@Suite("Tanıtım akışı")
struct OnboardingTests {

    // MARK: - Sıra

    @Test("Önce 4 slayt, sonra 5 kurulum adımı")
    func order() {
        #expect(OnboardingStage.all.count == 9)
        #expect(OnboardingStage.first == .intro(.counter))
        let firstFour = OnboardingStage.all.prefix(4).map(\.isIntro)
        #expect(firstFour == [true, true, true, true])
        #expect(OnboardingStage.all.last == .setup(.notifications))
    }

    @Test("Son slayttan sonra kurulumun ilk adımı, son adımdan sonra akış biter")
    func next() {
        #expect(OnboardingStage.intro(.counter).next == .intro(.journal))
        #expect(OnboardingStage.intro(.airQuality).next == .setup(.quitDate))
        #expect(OnboardingStage.setup(.photo).next == .setup(.notifications))
        #expect(OnboardingStage.setup(.notifications).next == nil)
    }

    @Test("Geri: kurulumun ilk adımından son slayta; ilk slaytta geri yok")
    func previous() {
        #expect(OnboardingStage.setup(.quitDate).previous == .intro(.airQuality))
        #expect(OnboardingStage.setup(.habit).previous == .setup(.quitDate))
        #expect(OnboardingStage.intro(.counter).previous == nil)
    }

    @Test("Atla: her slayttan kurulumun ilk adımına, kurulumda bir sonrakine")
    func skip() {
        for page in IntroPage.allCases {
            #expect(OnboardingStage.intro(page).skipped == .setup(.quitDate))
        }
        #expect(OnboardingStage.setup(.quitDate).skipped == .setup(.habit))
        #expect(OnboardingStage.setup(.notifications).skipped == nil)
    }

    @Test("Sigara geçmişi alışkanlıktan sonra, fotoğraftan önce soruluyor")
    func smokingHistoryOrder() {
        #expect(OnboardingStage.setup(.habit).next == .setup(.smokingHistory))
        #expect(OnboardingStage.setup(.smokingHistory).next == .setup(.photo))
        #expect(OnboardingStage.setup(.smokingHistory).skipped == .setup(.photo))
        #expect(SetupStep.smokingHistory.number == 3)
    }

    @Test("Adım numarası 1'den başlıyor")
    func stepNumber() {
        #expect(SetupStep.quitDate.number == 1)
        #expect(SetupStep.notifications.number == SetupStep.allCases.count)
    }

    // MARK: - Kime gösterilir

    @Test("Bayrak yazılmamışsa karar veriden, yazılmışsa bayraktan")
    func gate() {
        #expect(!OnboardingGate.isCompleted(storedFlag: nil, hasExistingData: false))
        #expect(OnboardingGate.isCompleted(storedFlag: nil, hasExistingData: true))
        #expect(OnboardingGate.isCompleted(storedFlag: true, hasExistingData: false))
        // Yarıda kalan tanıtım: veri olsa da gösterilmeye devam ediyor.
        #expect(!OnboardingGate.isCompleted(storedFlag: false, hasExistingData: true))
    }

    @Test("Yeni kurulum: veritabanı boş, bayrak kapalı olarak yazılıyor")
    func freshInstall() throws {
        let (context, defaults) = try makeEnvironment()
        OnboardingGate.markExistingUser(in: context, defaults: defaults)
        #expect(defaults.object(forKey: StorageKey.onboardingCompleted) as? Bool == false)
    }

    @Test("Yarıda kalan tanıtım: Bugün'ün açtığı deneme bayrağı açmıyor")
    func interruptedOnboarding() throws {
        let (context, defaults) = try makeEnvironment()
        // İlk açılış: veri yok, karar "kapalı".
        OnboardingGate.markExistingUser(in: context, defaults: defaults)
        // Tanıtımın altında Bugün denemeyi açtı; uygulama kapandı, yeniden açıldı.
        context.insert(QuitAttempt(startDate: .now))
        OnboardingGate.markExistingUser(in: context, defaults: defaults)
        #expect(defaults.object(forKey: StorageKey.onboardingCompleted) as? Bool == false)
    }

    @Test("Eski sürümden güncelleme: deneme varsa bayrak açılıyor")
    func existingUser() throws {
        let (context, defaults) = try makeEnvironment()
        context.insert(QuitAttempt(startDate: .now.addingTimeInterval(-86_400)))
        OnboardingGate.markExistingUser(in: context, defaults: defaults)
        #expect(defaults.bool(forKey: StorageKey.onboardingCompleted))
    }

    @Test("Yalnızca kayıt varsa da (deneme yok) bayrak açılıyor")
    func existingLogsOnly() throws {
        let (context, defaults) = try makeEnvironment()
        context.insert(CravingLog(intensity: 5, trigger: .stress, resisted: true))
        OnboardingGate.markExistingUser(in: context, defaults: defaults)
        #expect(defaults.bool(forKey: StorageKey.onboardingCompleted))
    }

    // MARK: - Taslak

    @Test("Kayıt yoksa taslak varsayılanlardan, varsa kayıtlı değerlerden başlıyor")
    func draftStart() throws {
        let (_, defaults) = try makeEnvironment()
        let fresh = OnboardingDraft.current(quitDate: .now, defaults: defaults)
        #expect(fresh.cigarettesPerDay == StorageDefault.cigarettesPerDay)
        #expect(fresh.pricePerPack == StorageDefault.pricePerPack)

        defaults.set(12, forKey: StorageKey.cigarettesPerDay)
        defaults.set(110.0, forKey: StorageKey.pricePerPack)
        let stored = OnboardingDraft.current(quitDate: .now, defaults: defaults)
        #expect(stored.cigarettesPerDay == 12)
        #expect(stored.pricePerPack == 110)
    }

    @Test("Yalnızca onaylanan adımlar yazılıyor; atlanan adımın değeri değişmiyor")
    func applyConfirmedOnly() throws {
        let (_, defaults) = try makeEnvironment()
        let launch = Date(timeIntervalSinceReferenceDate: 786_574_800)
        let attempt = QuitAttempt(startDate: launch)

        var draft = OnboardingDraft(quitDate: launch.addingTimeInterval(-3 * 86_400))
        draft.cigarettesPerDay = 30
        draft.confirm(.quitDate)          // alışkanlık atlandı
        draft.apply(to: defaults, attempt: attempt)

        #expect(attempt.startDate == launch.addingTimeInterval(-3 * 86_400))
        #expect(defaults.object(forKey: StorageKey.cigarettesPerDay) == nil)
    }

    @Test("Alışkanlık onaylanınca üç değer de yazılıyor; bırakma zamanı atlanınca deneme aynı kalıyor")
    func applyHabit() throws {
        let (_, defaults) = try makeEnvironment()
        let launch = Date(timeIntervalSinceReferenceDate: 786_574_800)
        let attempt = QuitAttempt(startDate: launch)

        var draft = OnboardingDraft(quitDate: launch.addingTimeInterval(-86_400),
                                    cigarettesPerDay: 15, cigarettesPerPack: 25, pricePerPack: 90)
        draft.confirm(.habit)
        draft.apply(to: defaults, attempt: attempt)

        #expect(attempt.startDate == launch)
        #expect(defaults.integer(forKey: StorageKey.cigarettesPerDay) == 15)
        #expect(defaults.integer(forKey: StorageKey.cigarettesPerPack) == 25)
        #expect(defaults.double(forKey: StorageKey.pricePerPack) == 90)
    }

    @Test("Sigara geçmişi kayıtlı değerden başlıyor, yalnızca onaylanınca yazılıyor")
    func applySmokingHistory() throws {
        let (_, defaults) = try makeEnvironment()
        #expect(OnboardingDraft.current(quitDate: .now, defaults: defaults).smokingHistory
                == StorageDefault.smokingHistory)
        defaults.set(SmokingHistory.oneYear.rawValue, forKey: StorageKey.smokingHistory)
        #expect(OnboardingDraft.current(quitDate: .now, defaults: defaults).smokingHistory == .oneYear)

        let attempt = QuitAttempt(startDate: .now)
        var draft = OnboardingDraft(quitDate: .now, smokingHistory: .tenPlusYears)
        draft.apply(to: defaults, attempt: attempt)          // adım atlandı
        #expect(defaults.string(forKey: StorageKey.smokingHistory) == SmokingHistory.oneYear.rawValue)

        draft.confirm(.smokingHistory)
        draft.apply(to: defaults, attempt: attempt)
        #expect(defaults.string(forKey: StorageKey.smokingHistory) == SmokingHistory.tenPlusYears.rawValue)
    }

    @Test("Kayıtlı geçmiş tanınmıyorsa (eski ya da bozuk değer) varsayılan")
    func unknownSmokingHistory() throws {
        let (_, defaults) = try makeEnvironment()
        defaults.set("twentyYears", forKey: StorageKey.smokingHistory)
        #expect(OnboardingDraft.current(quitDate: .now, defaults: defaults).smokingHistory
                == StorageDefault.smokingHistory)
    }

    @Test("Yıllık birikim Ayarlar'daki hesapla aynı: günde 20, pakette 20, 75 ₺ → 27.393,75 ₺")
    func yearlySaving() {
        let draft = OnboardingDraft(quitDate: .now, cigarettesPerDay: 20, cigarettesPerPack: 20, pricePerPack: 75)
        #expect(abs(draft.yearlySaving - 27_393.75) < 0.001)
        let empty = OnboardingDraft(quitDate: .now, cigarettesPerPack: 0)
        #expect(empty.yearlySaving == 0)
    }

    // MARK: - Yardımcılar

    /// Her test kendi bellek içi veritabanı ve kendi `UserDefaults` alanıyla:
    /// gerçek ayarlara dokunmuyor, testler birbirini etkilemiyor.
    private func makeEnvironment() throws -> (ModelContext, UserDefaults) {
        let container = try ModelContainer.smokeless(
            configuration: ModelConfiguration(isStoredInMemoryOnly: true)
        )
        let suite = "OnboardingTests.\(UUID().uuidString)"
        let defaults = try #require(UserDefaults(suiteName: suite))
        defaults.removePersistentDomain(forName: suite)
        return (ModelContext(container), defaults)
    }
}
