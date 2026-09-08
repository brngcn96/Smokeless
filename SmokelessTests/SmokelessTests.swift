//
//  SmokelessTests.swift
//  Smokeless Tests
//

import Testing
import Foundation
import SwiftData
@testable import Smokeless

// XCTest yerine Swift Testing kullanıyoruz.
//
// Farklar (UIKit tarafından geliyorsan alışman gereken şeyler):
//   • `XCTestCase` alt sınıfı yok — testler serbest fonksiyon ya da `struct` içinde metot.
//   • `setUp`/`tearDown` yok — her test için `struct`ın yeni bir örneği yaratılır,
//     kurulum `init`'te, temizlik `deinit`'te yapılır. İzolasyon bedava geliyor.
//   • `XCTAssertEqual(a, b)` yerine `#expect(a == b)` — normal Swift ifadesi yazıyorsun,
//     makro başarısızlıkta ifadenin içindeki değerleri tek tek raporluyor.
//   • Testler varsayılan olarak paralel ve async çalışır.

@Suite("Zemin")
struct FoundationTests {
    @Test("Proje Swift 6 dil modunda derleniyor")
    func swift6LanguageMode() {
        #if swift(>=6.0)
        #expect(Bool(true))
        #else
        Issue.record("Swift 6 dil modu kapalı — SWIFT_VERSION ayarını kontrol et.")
        #endif
    }
}

// MARK: - SwiftData ilişkileri

/// Her test kendi bellekte-yaşayan container'ını alıyor: diske yazılmıyor, testler
/// birbirini etkilemiyor. `init` burada `setUp`'ın yerini tutuyor.
@Suite("SwiftData ilişkileri")
@MainActor
struct RelationshipTests {

    /// Container'ı da saklıyoruz. Sadece `context`'i tutsaydık container `init`
    /// bitince serbest kalır, elimizde sahipsiz bir context kalırdı — testler
    /// mesajsız çökerdi (bir kez yaşadık).
    let container: ModelContainer
    let context: ModelContext

    init() throws {
        container = try ModelContainer(
            for: CravingLog.self, QuitAttempt.self,
            configurations: ModelConfiguration(isStoredInMemoryOnly: true)
        )
        context = container.mainContext
    }

    @Test("Tekil ucu set etmek çoklu ucu kendiliğinden dolduruyor")
    func inverseIsFilledAutomatically() throws {
        let attempt = QuitAttempt()
        context.insert(attempt)

        let log = CravingLog(intensity: 7, trigger: .coffee, resisted: true)
        log.attempt = attempt          // ← sadece bir tarafı yazıyoruz
        context.insert(log)

        #expect(attempt.cravings.count == 1)
        #expect(attempt.cravings.first === log)
    }

    @Test("Çoklu ucu doldurmak tekil ucu kendiliğinden dolduruyor")
    func inverseWorksBothWays() throws {
        let attempt = QuitAttempt()
        context.insert(attempt)

        let log = CravingLog(intensity: 4, trigger: .boredom, resisted: true)
        context.insert(log)
        attempt.cravings.append(log)   // ← bu sefer öbür taraftan

        #expect(log.attempt === attempt)
    }

    @Test("deleteRule .cascade — deneme silinince istekleri de siliniyor")
    func cascadeDeleteRemovesCravings() throws {
        let attempt = QuitAttempt()
        context.insert(attempt)

        for _ in 0..<3 {
            let log = CravingLog(intensity: 5, trigger: .stress, resisted: false)
            log.attempt = attempt
            context.insert(log)
        }
        try context.save()
        #expect(try context.fetchCount(FetchDescriptor<CravingLog>()) == 3)

        context.delete(attempt)
        try context.save()

        #expect(try context.fetchCount(FetchDescriptor<CravingLog>()) == 0)
    }

    @Test("activeOrNew süren denemeyi bulur, iki kez yaratmaz")
    func activeOrNewReusesExistingAttempt() throws {
        let first = QuitAttempt.activeOrNew(in: context)
        try context.save()

        let second = QuitAttempt.activeOrNew(in: context)

        #expect(first === second)
        #expect(try context.fetchCount(FetchDescriptor<QuitAttempt>()) == 1)
    }

    @Test("Bitmiş deneme aktif sayılmaz, yenisi açılır")
    func activeOrNewCreatesWhenPreviousEnded() throws {
        let old = QuitAttempt(startDate: .now.addingTimeInterval(-86_400))
        old.endDate = .now.addingTimeInterval(-3_600)
        context.insert(old)
        try context.save()

        let fresh = QuitAttempt.activeOrNew(in: context)

        #expect(fresh !== old)
        #expect(fresh.isActive)
        #expect(try context.fetchCount(FetchDescriptor<QuitAttempt>()) == 2)
    }

    @Test("Ters ilişki: aktarılan kayıt eski denemeden düşüyor")
    func movingLogUpdatesBothSides() throws {
        let first = QuitAttempt(startDate: .now.addingTimeInterval(-172_800))
        let second = QuitAttempt()
        context.insert(first)
        context.insert(second)

        let log = CravingLog(intensity: 6, trigger: .social, resisted: true)
        log.attempt = first
        context.insert(log)
        #expect(first.cravings.count == 1)

        log.attempt = second           // sahibini değiştiriyoruz

        #expect(first.cravings.isEmpty)      // eski taraf kendini temizledi
        #expect(second.cravings.count == 1)  // yeni taraf doldu
    }

    @Test("Direnme oranı ilişkiden hesaplanıyor")
    func resistanceRateUsesRelationship() throws {
        let attempt = QuitAttempt()
        context.insert(attempt)

        for resisted in [true, true, true, false] {
            let log = CravingLog(intensity: 5, trigger: .other, resisted: resisted)
            log.attempt = attempt
            context.insert(log)
        }

        #expect(attempt.resistanceRate == 0.75)
    }
}

// MARK: - Arka plan aktörü

/// Bu suite `@MainActor` DEĞİL — `CravingStore` bir aktör, metotlarını `await` ile
/// çağırıyoruz ve iş ana thread dışında dönüyor.
@Suite("Arka plan aktörü")
struct CravingStoreTests {

    private func makeContainer() throws -> ModelContainer {
        try ModelContainer(
            for: CravingLog.self, QuitAttempt.self,
            configurations: ModelConfiguration(isStoredInMemoryOnly: true)
        )
    }

    @Test("Toplu ekleme aktörün kendi context'inde çalışıyor")
    func seedInsertsInBulk() async throws {
        let container = try makeContainer()
        let store = CravingStore(modelContainer: container)

        try await store.seedDemoData(count: 50)
        let summary = try await store.summary(since: .distantPast)

        #expect(summary.total == 50)
        #expect(summary.averageIntensity > 0)
    }

    @Test("Aktörün yazdığını ana context de görüyor")
    @MainActor
    func mainContextSeesActorWrites() async throws {
        let container = try makeContainer()
        let store = CravingStore(modelContainer: container)

        try await store.seedDemoData(count: 12)

        // Aynı container, farklı context. `save()` sonrası ana context görebiliyor.
        let count = try container.mainContext.fetchCount(FetchDescriptor<CravingLog>())
        #expect(count == 12)
    }

    @Test("Toplu silme")
    func deleteAllRemovesEverything() async throws {
        let container = try makeContainer()
        let store = CravingStore(modelContainer: container)

        try await store.seedDemoData(count: 20)
        try await store.deleteAllCravings()

        let summary = try await store.summary(since: .distantPast)
        #expect(summary.total == 0)
    }

    @Test("Özet Sendable — aktör sınırından geçebiliyor")
    func summaryCrossesActorBoundary() async throws {
        let container = try makeContainer()
        let store = CravingStore(modelContainer: container)
        try await store.seedDemoData(count: 30)

        let summary: CravingSummary = try await store.summary(since: .distantPast)

        #expect(summary.total == 30)
        #expect(summary.resistanceRate >= 0 && summary.resistanceRate <= 1)
    }
}

// MARK: - Hesap motoru

/// Saf mantık testleri: container yok, view yok, `Date()` yok.
/// `now` parametre olduğu için "3 gün sonra ne olur?" sorusunu sorabiliyoruz.
@Suite("QuitCalculator")
struct QuitCalculatorTests {

    private let quitDate = Date(timeIntervalSince1970: 1_700_000_000)

    private func makeCalculator() -> QuitCalculator {
        QuitCalculator(
            quitDate: quitDate,
            cigarettesPerDay: 20,
            cigarettesPerPack: 20,
            pricePerPack: 75
        )
    }

    @Test("Geçen süre doğru")
    func elapsedIsCorrect() {
        let calc = makeCalculator()
        let now = quitDate.addingTimeInterval(3 * 86_400)
        #expect(calc.elapsed(at: now) == 3 * 86_400)
    }

    @Test("Gelecekteki bırakma tarihi negatif süre üretmiyor")
    func futureQuitDateClampsToZero() {
        let calc = makeCalculator()
        #expect(calc.elapsed(at: quitDate.addingTimeInterval(-5_000)) == 0)
    }

    @Test("10 günde 200 sigara içilmemiş")
    func avoidedCount() {
        let calc = makeCalculator()
        let now = quitDate.addingTimeInterval(10 * 86_400)
        #expect(calc.cigarettesAvoided(at: now) == 200)
    }

    @Test("10 günde 750 lira birikmiş")
    func moneySaved() {
        let calc = makeCalculator()
        let now = quitDate.addingTimeInterval(10 * 86_400)
        #expect(calc.moneySaved(at: now) == 750)
    }

    @Test("Paket adedi sıfır verilse bile bölme hatası olmuyor")
    func zeroPackSizeIsClamped() {
        let calc = QuitCalculator(
            quitDate: quitDate, cigarettesPerDay: 20,
            cigarettesPerPack: 0, pricePerPack: 75
        )
        #expect(calc.cigarettesPerPack == 1)
        #expect(calc.moneySaved(at: quitDate.addingTimeInterval(86_400)).isFinite)
    }

    @Test(
        "Kilometre taşları doğru zamanda geçiliyor",
        arguments: [
            (TimeInterval(0), 0),
            (TimeInterval(20 * 60), 1),
            (TimeInterval(86_400), 3),
            (TimeInterval(3 * 86_400), 5)
        ]
    )
    func milestonesUnlockOnSchedule(elapsed: TimeInterval, expectedCount: Int) {
        let calc = makeCalculator()
        let now = quitDate.addingTimeInterval(elapsed)
        #expect(calc.reachedMilestones(at: now).count == expectedCount)
    }

    @Test("Sıradaki taş ve ilerleme oranı")
    func nextMilestoneAndProgress() {
        let calc = makeCalculator()
        // 20 dk ile 8 saat arasında tam ortada
        let midpoint = 20.0 * 60 + (8 * 3_600 - 20 * 60) / 2
        let now = quitDate.addingTimeInterval(midpoint)

        // Başlık yerine `id` ile doğruluyoruz: `title` artık `LocalizedStringResource`,
        // yani çevrilebilir bir metin. Test çevirinin metnine bağlanırsa İngilizce
        // dil eklendiği gün kırmızıya döner. Testin iddiası "hangi taş sırada",
        // "o taşın Türkçe adı ne" değil.
        #expect(calc.nextMilestone(at: now)?.id == 1)
        #expect(abs(calc.progressToNextMilestone(at: now) - 0.5) < 0.001)
    }

    @Test("Tüm taşlar geçilince sıradaki yok, ilerleme tam")
    func allMilestonesReached() {
        let calc = makeCalculator()
        let now = quitDate.addingTimeInterval(50 * 365 * 86_400)
        #expect(calc.nextMilestone(at: now) == nil)
        #expect(calc.progressToNextMilestone(at: now) == 1)
    }
}

// `ElapsedFormatterTests` buradaydı. Faz 7'de `ElapsedFormatter` silinip yerini
// `Duration.formatted(.units(...))` alınca testleri de silindi.
//
// Yerine yenisini yazmadık, çünkü test edilecek bir şey kalmadı: biçimlendirmeyi
// artık Foundation yapıyor. "12 gün 4 saat" çıktısını doğrulasaydık **standart
// kütüphaneyi** test etmiş olurduk — üstelik metin bölge verisine bağlı olduğu için
// iOS sürümü değiştiğinde sebepsiz kırmızıya dönebilirdi.
//
// Kural: sildiğin kodun testini de sil. Kendi mantığını test et, sistemin mantığını değil.

// MARK: - Form doğrulama (typed throws)

@Suite("CravingDraft")
struct CravingDraftTests {

    @Test("Geçerli taslak kayıt üretiyor")
    func validDraftProducesLog() throws {
        var draft = CravingDraft()
        draft.intensity = 7
        draft.trigger = .coffee
        draft.resisted = true
        draft.note = "  kahve molası  "

        let log = try draft.makeLog()

        #expect(log.intensity == 7)
        #expect(log.trigger == .coffee)
        #expect(log.resisted)
        #expect(log.note == "kahve molası")   // baş/son boşluklar kırpıldı
    }

    @Test("Aralık dışı şiddet reddediliyor", arguments: [0, 11, -3, 99])
    func rejectsOutOfRangeIntensity(value: Int) {
        var draft = CravingDraft()
        draft.intensity = value

        // Typed throws: `error` doğrudan CravingDraftError, cast yok.
        #expect(throws: CravingDraftError.intensityOutOfRange(value)) {
            try draft.validate()
        }
    }

    @Test("Çok uzun not reddediliyor")
    func rejectsLongNote() {
        var draft = CravingDraft()
        draft.note = String(repeating: "a", count: CravingDraft.maxNoteLength + 1)

        #expect(throws: CravingDraftError.noteTooLong(CravingDraft.maxNoteLength + 1)) {
            try draft.validate()
        }
    }

    @Test("Sınır değerler kabul ediliyor", arguments: [1, 10])
    func acceptsBoundaryIntensity(value: Int) throws {
        var draft = CravingDraft()
        draft.intensity = value
        try draft.validate()
    }

    @Test("Tam sınır uzunluğundaki not kabul ediliyor")
    func acceptsMaxLengthNote() throws {
        var draft = CravingDraft()
        draft.note = String(repeating: "a", count: CravingDraft.maxNoteLength)
        try draft.validate()
    }
}

// MARK: - Grafik toplulaştırma

@Suite("CravingAggregator")
struct CravingAggregatorTests {

    /// Sabit takvim + sabit "şimdi": testler makinenin saat dilimine göre kaymasın.
    private let calendar: Calendar = {
        var cal = Calendar(identifier: .gregorian)
        cal.timeZone = TimeZone(secondsFromGMT: 0)!
        return cal
    }()

    private let now = Date(timeIntervalSince1970: 1_700_000_000)   // 2023-11-14 22:13 UTC

    private func point(daysAgo: Int = 0, trigger: CravingTrigger = .other, resisted: Bool = true, intensity: Int = 5) -> CravingPoint {
        CravingPoint(
            date: now.addingTimeInterval(-Double(daysAgo) * 86_400),
            trigger: trigger,
            resisted: resisted,
            intensity: intensity
        )
    }

    @Test("Boş günler de dönüyor — eksen sıçramasın")
    func emptyDaysAreIncluded() {
        let tallies = CravingAggregator.dailyTallies(
            from: [point(daysAgo: 0)], days: 7, endingAt: now, calendar: calendar
        )

        #expect(tallies.count == 7)
        #expect(tallies.last?.total == 1)      // bugün
        #expect(tallies.first?.total == 0)     // 6 gün önce
    }

    @Test("Direnilen ve içilen ayrı sayılıyor")
    func splitsByOutcome() {
        let points = [
            point(daysAgo: 0, resisted: true),
            point(daysAgo: 0, resisted: true),
            point(daysAgo: 0, resisted: false)
        ]
        let tallies = CravingAggregator.dailyTallies(
            from: points, days: 3, endingAt: now, calendar: calendar
        )

        #expect(tallies.last?.resisted == 2)
        #expect(tallies.last?.smoked == 1)
        #expect(tallies.last?.total == 3)
    }

    @Test("Pencere dışındaki kayıtlar sayılmıyor")
    func ignoresPointsOutsideWindow() {
        let tallies = CravingAggregator.dailyTallies(
            from: [point(daysAgo: 30)], days: 7, endingAt: now, calendar: calendar
        )
        #expect(tallies.allSatisfy { $0.total == 0 })
    }

    @Test("Günler eskiden yeniye sıralı")
    func talliesAreChronological() {
        let tallies = CravingAggregator.dailyTallies(
            from: [], days: 5, endingAt: now, calendar: calendar
        )
        #expect(tallies == tallies.sorted { $0.day < $1.day })
    }

    @Test("Tetikleyiciler çoktan aza sıralı")
    func triggersSortedByCount() {
        let points = [
            point(trigger: .coffee), point(trigger: .coffee), point(trigger: .coffee),
            point(trigger: .stress), point(trigger: .stress),
            point(trigger: .meal)
        ]
        let tallies = CravingAggregator.triggerTallies(from: points)

        #expect(tallies.map(\.trigger) == [.coffee, .stress, .meal])
        #expect(tallies.map(\.count) == [3, 2, 1])
    }

    @Test("Eşit sayıda tetikleyicide sıralama kararlı")
    func tiesAreBrokenAlphabetically() {
        let points = [point(trigger: .stress), point(trigger: .coffee)]
        let first = CravingAggregator.triggerTallies(from: points)
        let second = CravingAggregator.triggerTallies(from: points.reversed())

        #expect(first.map(\.trigger) == second.map(\.trigger))
    }

    @Test("Hiç görülmeyen tetikleyici listede yok")
    func absentTriggersAreOmitted() {
        let tallies = CravingAggregator.triggerTallies(from: [point(trigger: .coffee)])
        #expect(tallies.count == 1)
    }

    @Test("Direnme oranı ve ortalama şiddet")
    func rateAndAverage() {
        let points = [
            point(resisted: true, intensity: 4),
            point(resisted: true, intensity: 6),
            point(resisted: true, intensity: 8),
            point(resisted: false, intensity: 10)
        ]
        #expect(CravingAggregator.resistanceRate(of: points) == 0.75)
        #expect(CravingAggregator.averageIntensity(of: points) == 7)
    }

    @Test("Boş girdi çökmüyor")
    func emptyInputIsSafe() {
        #expect(CravingAggregator.resistanceRate(of: []) == 0)
        #expect(CravingAggregator.averageIntensity(of: []) == 0)
        #expect(CravingAggregator.triggerTallies(from: []).isEmpty)
        #expect(CravingAggregator.dailyTallies(from: [], days: 0, endingAt: now, calendar: calendar).isEmpty)
    }
}

// MARK: - Ağ katmanı

/// Kaç kez çağrıldığını sayan sahte servis. `actor` çünkü sayaç değişken durum ve
/// `QuoteService` `Sendable` olmak zorunda.
actor CountingQuoteService: QuoteService {
    private(set) var callCount = 0

    func randomQuote() async throws(NetworkError) -> Quote {
        callCount += 1
        return Quote(id: 1, text: "Test sözü", author: "Test")
    }
}

@Suite("MotivationStore")
@MainActor
struct MotivationStoreTests {

    private let sample = Quote(id: 7, text: "Bugün başla.", author: "Kimse")

    /// Her test kendi `UserDefaults` alanını alıyor.
    ///
    /// ⚠️ Bu yardımcı Faz 6'da önbellek eklenince **zorunlu** hâle geldi. Öncesinde
    /// `MotivationStore(service:)` varsayılan `.standard`'ı kullanıyordu ve sorun
    /// yoktu — çünkü store hiçbir şey saklamıyordu. Önbellek gelince aynı testler
    /// makinede kalan gerçek veriyi okumaya başladı ve `loadIfNeeded` ağa hiç
    /// çıkmadan önbellekten döndü. Test temiz simülatörde geçiyor, ikinci
    /// çalıştırmada düşüyordu — klasik **paylaşılan durum kirlenmesi**.
    private func isolatedDefaults() -> UserDefaults {
        UserDefaults(suiteName: "test-\(UUID().uuidString)")!
    }

    @Test("Başlangıçta idle")
    func startsIdle() {
        let store = MotivationStore(service: PreviewQuoteService(result: .success(sample)), defaults: isolatedDefaults())
        #expect(store.state == .idle)
    }

    @Test("Başarılı istek loaded durumuna geçiriyor")
    func successLoadsQuote() async {
        let store = MotivationStore(service: PreviewQuoteService(result: .success(sample)), defaults: isolatedDefaults())
        await store.reload()
        #expect(store.state == .loaded(sample))
    }

    @Test("Hata failed durumuna geçiriyor ve mesaj taşıyor")
    func failurePropagatesError() async {
        let store = MotivationStore(service: PreviewQuoteService(result: .failure(.offline)), defaults: isolatedDefaults())
        await store.reload()
        #expect(store.state == .failed(.offline))
    }

    @Test("İptal hata sayılmıyor — idle'a dönüyor")
    func cancellationIsNotAnError() async {
        let store = MotivationStore(service: PreviewQuoteService(result: .failure(.cancelled)), defaults: isolatedDefaults())
        await store.reload()
        #expect(store.state == .idle)
    }

    @Test("loadIfNeeded yüklüyse tekrar istek atmıyor")
    func loadIfNeededIsIdempotent() async {
        let service = CountingQuoteService()
        let store = MotivationStore(service: service, defaults: isolatedDefaults())

        await store.loadIfNeeded()
        await store.loadIfNeeded()
        await store.loadIfNeeded()

        #expect(await service.callCount == 1)
    }

    @Test("reload her çağrıldığında yeniden istiyor")
    func reloadAlwaysRefetches() async {
        let service = CountingQuoteService()
        let store = MotivationStore(service: service, defaults: isolatedDefaults())

        await store.reload()
        await store.reload()

        #expect(await service.callCount == 2)
    }

    @Test(
        "Her hata tipinin okunur bir mesajı var",
        arguments: [
            NetworkError.offline,
            .timedOut,
            .tlsFailure,
            .badStatus(500),
            .decodingFailed,
            .cancelled,
            .unknown
        ]
    )
    func everyErrorHasMessage(error: NetworkError) {
        #expect(!String(localized: error.message).isEmpty)
    }
}

@Suite("Quote çözümleme")
struct QuoteDecodingTests {

    @Test("API'nin 'quote' alanı 'text'e eşleniyor")
    func mapsQuoteFieldToText() throws {
        let json = Data("""
        {"id": 926, "quote": "Wars Are Caused By Undefended Wealth.", "author": "Ernest Hemingway"}
        """.utf8)

        let quote = try JSONDecoder().decode(Quote.self, from: json)

        #expect(quote.id == 926)
        #expect(quote.text == "Wars Are Caused By Undefended Wealth.")
        #expect(quote.author == "Ernest Hemingway")
    }

    @Test("Eksik alan çözümleme hatası veriyor")
    func missingFieldThrows() {
        let json = Data(#"{"id": 1, "author": "X"}"#.utf8)
        #expect(throws: (any Error).self) {
            try JSONDecoder().decode(Quote.self, from: json)
        }
    }
}
