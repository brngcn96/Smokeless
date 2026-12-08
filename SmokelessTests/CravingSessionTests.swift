//
//  CravingSessionTests.swift
//  SmokelessTests
//

import Testing
import Foundation
import SwiftUI
@testable import Smokeless

/// Faz 10 Parça 6: "İstek geldi" akışının ve Günlük'ün saf kuralları; akış düzeninin
/// satır hesabı; yeni yazı/zemin çiftlerinin kontrastı.
@Suite("İstek akışı ve Günlük")
struct CravingSessionTests {

    // MARK: - Nefes adımı

    @Test("Üç nefes: 15 adım, 15 saniye, her nefes Bekle'yle başlayıp Ver'le bitiyor")
    func breathingSteps() {
        let steps = BreathingSession.steps
        #expect(steps.count == BreathingSession.cycles * BreathPhase.allCases.count)
        #expect(abs(BreathingSession.totalDuration - Double(BreathingSession.cycles) * DS.Motion.breathCycle) < 1e-9)
        for cycle in 1...BreathingSession.cycles {
            let phases = steps.filter { $0.cycle == cycle }.map(\.phase)
            #expect(phases.first == .rest)
            #expect(phases.last == .exhale)
        }
    }

    @Test("Dolum ve şişme aynı yönergeyi gösteriyor (yazı yarıda değişmesin)")
    func instructions() {
        #expect(BreathPhase.filling.instruction.key == BreathPhase.inhale.instruction.key)
        #expect(BreathPhase.hold.instruction.key != BreathPhase.exhale.instruction.key)
    }

    // MARK: - Pofi

    @Test("Şiddete göre yüz", arguments: [
        (1, PofiMood.happy), (3, .happy), (4, .calm), (7, .calm), (8, .support), (10, .support),
    ])
    func moodForIntensity(intensity: Int, mood: PofiMood) {
        #expect(PofiMood.forIntensity(intensity) == mood)
    }

    @Test("Tepki: Direndim kutlanıyor, İçtim destekleniyor; İçtim'de haptic yok")
    func outcome() {
        #expect(CravingOutcome(resisted: true).mood == .celebrate)
        #expect(CravingOutcome(resisted: false).mood == .support)
        #expect(SensoryFeedback.cravingSaved(resisted: true) != nil)
        #expect(SensoryFeedback.cravingSaved(resisted: false) == nil)
    }

    // MARK: - Günlük bölümleri

    private var istanbul: Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "Europe/Istanbul")!
        return calendar
    }

    private func date(_ day: Int, _ hour: Int, _ minute: Int = 0) -> Date {
        istanbul.date(from: DateComponents(year: 2026, month: 12, day: day, hour: hour, minute: minute))!
    }

    @Test("Kayıtlar güne göre gruplanıyor, sıra korunuyor; gece yarısı sınırı")
    func grouping() {
        let dates = [date(8, 14), date(8, 0, 1), date(7, 23, 59), date(5, 9)]
        let sections = JournalSections.group(dates, date: { $0 }, calendar: istanbul)
        #expect(sections.map(\.items.count) == [2, 1, 1])
        #expect(sections.map(\.day) == [date(8, 0), date(7, 0), date(5, 0)])
        #expect(sections[0].items == [date(8, 14), date(8, 0, 1)])
        #expect(JournalSections.group([Date](), date: { $0 }).isEmpty)
    }

    @Test("Bölüm başlıkları: Bugün, Dün, tarih; başka yılda yıl da yazıyor")
    func titles() {
        let tr = Locale(identifier: "tr_TR")
        let now = date(8, 15)
        let title = { JournalSections.title(for: $0, now: now, calendar: self.istanbul, locale: tr) }
        #expect(title(date(8, 0)) == "Bugün")
        #expect(title(date(7, 0)) == "Dün")
        #expect(title(date(5, 0)).contains("Ara"))
        #expect(!title(date(5, 0)).contains("2026"))
        let lastYear = istanbul.date(from: DateComponents(year: 2025, month: 12, day: 31))!
        #expect(title(lastYear).contains("2025"))
    }

    // MARK: - Akış düzeni

    @Test("Satır dolunca alta geçiyor; tek başına sığmayan öğe kendi satırında")
    func flowRows() {
        let size = CGSize(width: 40, height: 20)
        let rows = FlowRows(sizes: [size, size, size], maxWidth: 100, spacing: 10, lineSpacing: 5)
        #expect(rows.origins == [CGPoint(x: 0, y: 0), CGPoint(x: 50, y: 0), CGPoint(x: 0, y: 25)])
        #expect(rows.size == CGSize(width: 90, height: 45))

        let wide = FlowRows(sizes: [CGSize(width: 150, height: 20), size], maxWidth: 100, spacing: 10, lineSpacing: 5)
        #expect(wide.origins == [.zero, CGPoint(x: 0, y: 25)])
        #expect(FlowRows(sizes: [], maxWidth: 100, spacing: 10, lineSpacing: 5).size == .zero)
    }

    // MARK: - Kontrast

    @Test("Formun ve tepkinin yazıları zemininde okunuyor", arguments: [ColorScheme.light, .dark])
    @MainActor
    func contrast(scheme: ColorScheme) {
        // Bölüm başlıkları ve açıklamalar gruplu zeminde.
        #expect(ColorContrast.ratio(.labelSecondary, on: .bgGrouped, scheme) >= 4.5)
        // Slider uçları kartta.
        #expect(ColorContrast.ratio(.labelSecondary, on: .bgGroupedSecondary, scheme) >= 4.5)
        // "+1 direnç": büyük, kalın yazı (3:1 yeter, 4.5 hedef).
        #expect(ColorContrast.ratio(.accentOnSubtle, on: .bgGrouped, scheme) >= 4.5)
        // Hata metni.
        #expect(ColorContrast.ratio(.statusDanger, on: .bgGrouped, scheme) >= 3)
    }
}
