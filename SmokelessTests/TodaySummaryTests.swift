//
//  TodaySummaryTests.swift
//  SmokelessTests
//

import Testing
import Foundation
import SwiftUI
@testable import Smokeless

/// Faz 10 Parça 5: Bugün ekranının saf kuralları (sayacın parçaları, kilometre taşı
/// hâlleri ve karttaki üç satır) ve yeni kartlardaki yazı/zemin çiftlerinin kontrastı.
@Suite("Bugün")
struct TodaySummaryTests {
    private let tr = Locale(identifier: "tr_TR")
    private let all = HealthMilestone.all

    // MARK: - Sayaç

    @Test("Geçen süre tam güne ve kalana bölünüyor, gün aşağı kesiliyor")
    func elapsedParts() {
        let parts = ElapsedParts(seconds: 2 * 86_400 + 23 * 3_600 + 59 * 60 + 59.9)
        #expect(parts.days == 2)
        #expect(parts.remainder == 23 * 3_600 + 59 * 60 + 59)
        #expect(ElapsedParts(seconds: -5) == ElapsedParts(seconds: 0))
    }

    @Test("Sayaç metinleri: \"3 gün\" ve sıfırları görünen \"04 sa 12 dk 08 sn\"")
    func counterTexts() {
        let parts = ElapsedParts(seconds: 3 * 86_400 + 4 * 3_600 + 12 * 60 + 8)
        // Biçimlendirici sayı ile birim arasına bölünmez dar boşluk (U+202F) koyuyor.
        #expect(parts.daysText(locale: tr).replacing("\u{202F}", with: " ") == "3 gün")
        let time = parts.timeText(locale: tr)
        #expect(time.contains("04"))
        #expect(time.contains("12"))
        #expect(time.contains("08"))
        // Saniyeler değişirken metnin uzunluğu sabit kalıyor (kart zıplamasın).
        let other = ElapsedParts(seconds: 3 * 86_400 + 11 * 3_600 + 1).timeText(locale: tr)
        #expect(other.count == time.count)
    }

    // MARK: - Kilometre taşı hâli

    @Test("Geçilen, sıradaki ve kilitli taşlar")
    func milestoneStates() {
        let elapsed: TimeInterval = 3.5 * 86_400 // 3 gün geçildi, sıradaki 2 hafta
        #expect(all[4].state(elapsed: elapsed) == .reached)
        #expect(all[6].state(elapsed: elapsed) == .locked)
        guard case let .next(progress, remaining) = all[5].state(elapsed: elapsed) else {
            Issue.record("2 hafta sıradaki olmalı")
            return
        }
        #expect(abs(progress - 0.5 / 11) < 0.0001) // 3 günden 14 güne 11 günlük yolun yarım günü
        #expect(remaining == 14 * 86_400 - elapsed)
    }

    @Test("Tam sınırda taş geçilmiş sayılıyor")
    func boundaryIsReached() {
        #expect(all[0].state(elapsed: all[0].after) == .reached)
        #expect(all[1].state(elapsed: all[0].after) == .next(progress: 0, remaining: all[1].after - all[0].after))
    }

    // MARK: - Karttaki üç satır

    @Test("Bugün kartı: son geçilen, sıradaki, ondan sonraki", arguments: [
        (3.5 * 86_400, [4, 5, 6]),   // ortada
        (60.0, [0, 1, 2]),           // hiçbiri geçilmedi: sıradaki + iki kilitli
        (21 * 60.0, [0, 1, 2]),      // ilk taş geçildi
        (1e10, [8, 9, 10]),          // hepsi geçildi: son üçü
    ])
    func summaryWindow(elapsed: TimeInterval, ids: [Int]) {
        let summary = HealthMilestone.summary(elapsed: elapsed)
        #expect(summary.map(\.milestone.id) == ids)
    }

    @Test("Karttaki satırlarda en çok bir sıradaki var")
    func summaryHasSingleNext() {
        for elapsed in stride(from: 0.0, through: 400 * 86_400, by: 3_600 * 7) {
            let nexts = HealthMilestone.summary(elapsed: elapsed).filter {
                if case .next = $0.state { true } else { false }
            }
            #expect(nexts.count <= 1)
        }
    }

    @Test("Kalan süre kısa: en çok iki birim, en az bir dakika")
    func remainingText() {
        let text = MilestoneRow.remainingText(86_400 + 23 * 3_600 + 40 * 60, locale: tr)
        #expect(text.hasPrefix("1"))
        #expect(text.contains("23"))
        #expect(!text.contains("40"))
        #expect(MilestoneRow.remainingText(5, locale: tr).contains("1"))
    }

    // MARK: - Kontrast

    @Test("Sayaç kartı ve kilometre taşı yazıları zemininde okunuyor", arguments: [ColorScheme.light, .dark])
    @MainActor
    func contrast(scheme: ColorScheme) {
        // Kahraman kartın açık accent zemini.
        #expect(ColorContrast.ratio(.labelPrimary, on: .accentSubtle, scheme) >= 4.5)
        #expect(ColorContrast.ratio(.accentOnSubtle, on: .accentSubtle, scheme) >= 4.5)
        // İç kutu ve kartlar.
        #expect(ColorContrast.ratio(.labelSecondary, on: .bgGroupedSecondary, scheme) >= 4.5)
        // "14 sa kaldı": küçük ama kalın; 4.5 hedefleniyor.
        #expect(ColorContrast.ratio(.featureMilestoneOnSubtle, on: .bgGroupedSecondary, scheme) >= 4.5)
        // Söz kartı.
        #expect(ColorContrast.ratio(.featureJournalOnSubtle, on: .featureJournalSubtle, scheme) >= 4.5)
    }
}
