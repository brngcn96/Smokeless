//
//  FilteringTests.swift
//  Smokeless Tests
//

import Testing
import Foundation
import SwiftData
@testable import Smokeless

// MARK: - Zaman aralığı süzgeci

@Suite("CravingAggregator.filter")
struct RangeFilterTests {

    private let calendar: Calendar = {
        var cal = Calendar(identifier: .gregorian)
        cal.timeZone = TimeZone(secondsFromGMT: 0)!
        return cal
    }()

    private let now = Date(timeIntervalSince1970: 1_700_000_000)

    private func point(daysAgo: Double) -> CravingPoint {
        CravingPoint(
            date: now.addingTimeInterval(-daysAgo * 86_400),
            trigger: .other,
            resisted: true,
            intensity: 5
        )
    }

    @Test("days nil ise hepsi dönüyor")
    func nilKeepsEverything() {
        let points = [point(daysAgo: 0), point(daysAgo: 400)]
        let result = CravingAggregator.filter(points, lastDays: nil, endingAt: now, calendar: calendar)
        #expect(result.count == 2)
    }

    @Test("Pencere dışındakiler eleniyor")
    func dropsOlderPoints() {
        let points = [point(daysAgo: 1), point(daysAgo: 3), point(daysAgo: 40)]
        let result = CravingAggregator.filter(points, lastDays: 7, endingAt: now, calendar: calendar)
        #expect(result.count == 2)
    }

    @Test("Sınır günün başındaki kayıt dahil")
    func includesBoundaryDay() {
        // 7 gün önceki günün tam başlangıcı — sınırın üstünde, dahil olmalı.
        let cutoff = calendar.date(byAdding: .day, value: -7, to: calendar.startOfDay(for: now))!
        let points = [CravingPoint(date: cutoff, trigger: .other, resisted: true, intensity: 5)]

        let result = CravingAggregator.filter(points, lastDays: 7, endingAt: now, calendar: calendar)
        #expect(result.count == 1)
    }

    @Test("Sınırın bir saniye öncesi hariç")
    func excludesJustBeforeBoundary() {
        let cutoff = calendar.date(byAdding: .day, value: -7, to: calendar.startOfDay(for: now))!
        let points = [CravingPoint(date: cutoff.addingTimeInterval(-1), trigger: .other, resisted: true, intensity: 5)]

        let result = CravingAggregator.filter(points, lastDays: 7, endingAt: now, calendar: calendar)
        #expect(result.isEmpty)
    }

    @Test("Boş girdi boş çıktı")
    func emptyStaysEmpty() {
        #expect(CravingAggregator.filter([], lastDays: 7, endingAt: now, calendar: calendar).isEmpty)
    }
}

@Suite("InsightsRange")
struct InsightsRangeTests {

    @Test("Gün karşılıkları")
    func dayMapping() {
        #expect(InsightsRange.week.days == 7)
        #expect(InsightsRange.month.days == 30)
        #expect(InsightsRange.all.days == nil)
    }

    @Test("Her seçeneğin başlığı var", arguments: InsightsRange.allCases)
    func everyCaseHasTitle(range: InsightsRange) {
        #expect(!String(localized: range.title).isEmpty)
    }
}

// MARK: - Günlük süzgeci (#Predicate gerçekten çalışıyor mu)

/// Bu testler `#Predicate`'in **veritabanı tarafında** doğru çalıştığını doğruluyor.
/// Bellekte `filter` çağırsak sorguyu değil Swift'i test etmiş olurduk.
@Suite("JournalFilter")
@MainActor
struct JournalFilterTests {

    let container: ModelContainer
    let context: ModelContext

    init() throws {
        container = try ModelContainer(
            for: CravingLog.self, QuitAttempt.self,
            configurations: ModelConfiguration(isStoredInMemoryOnly: true)
        )
        context = container.mainContext

        // 3 direnilmiş, 2 direnilmemiş
        for resisted in [true, true, true, false, false] {
            context.insert(CravingLog(intensity: 5, trigger: .other, resisted: resisted))
        }
        try context.save()
    }

    private func count(for filter: JournalFilter) throws -> Int {
        try context.fetchCount(FetchDescriptor<CravingLog>(predicate: filter.predicate))
    }

    @Test("Tümü → 5 kayıt")
    func allReturnsEverything() throws {
        #expect(try count(for: .all) == 5)
    }

    @Test("Direndim → 3 kayıt")
    func resistedFiltersCorrectly() throws {
        #expect(try count(for: .resisted) == 3)
    }

    @Test("İçtim → 2 kayıt")
    func smokedFiltersCorrectly() throws {
        #expect(try count(for: .smoked) == 2)
    }

    @Test("Filtreler birbirini tamamlıyor")
    func filtersPartitionTheSet() throws {
        #expect(try count(for: .resisted) + count(for: .smoked) == count(for: .all))
    }

    @Test("Her seçeneğin başlığı var", arguments: JournalFilter.allCases)
    func everyCaseHasTitle(filter: JournalFilter) {
        #expect(!String(localized: filter.title).isEmpty)
    }
}
