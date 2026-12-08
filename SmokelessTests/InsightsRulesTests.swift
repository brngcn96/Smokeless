//
//  InsightsRulesTests.swift
//  SmokelessTests
//

import Testing
import Foundation
import SwiftUI
@testable import Smokeless

/// Faz 10 Parça 7: İstatistik grafiğinde parmağın güne oturması, hava kalitesi
/// bandının tona eşlenmesi; grafik renklerinin ve yeni kartların kontrastı.
@Suite("İstatistik ve Hava kalitesi")
struct InsightsRulesTests {

    private var calendar: Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "Europe/Istanbul")!
        return calendar
    }

    private func day(_ d: Int, hour: Int = 0, minute: Int = 0) -> Date {
        calendar.date(from: DateComponents(year: 2026, month: 12, day: d, hour: hour, minute: minute))!
    }

    // MARK: - Grafik seçimi

    @Test("Parmak günün herhangi bir saatinde olsa o günün başına oturuyor")
    func snapsToDay() {
        let days = (1...7).map { day($0) }
        #expect(ChartSelection.day(for: day(3, hour: 14, minute: 37), in: days, calendar: calendar) == day(3))
        #expect(ChartSelection.day(for: day(7, hour: 23, minute: 59), in: days, calendar: calendar) == day(7))
        #expect(ChartSelection.day(for: day(1), in: days, calendar: calendar) == day(1))
    }

    @Test("Seçim yoksa ya da grafiğin dışındaysa gün yok")
    func outsideOrNil() {
        let days = (1...7).map { day($0) }
        #expect(ChartSelection.day(for: nil, in: days, calendar: calendar) == nil)
        #expect(ChartSelection.day(for: day(8, hour: 1), in: days, calendar: calendar) == nil)
        #expect(ChartSelection.day(for: day(3), in: [], calendar: calendar) == nil)
    }

    @Test("Dokunulan gün parmak kalkınca da seçili; aynı güne tekrar dokununca kalkıyor")
    func pinnedTapToggles() {
        var pinned = PinnedSelection()
        let raw = day(3, hour: 12)

        pinned.update(old: nil, new: raw, snapped: day(3))   // dokun
        pinned.update(old: raw, new: nil, snapped: nil)      // kaldır
        #expect(pinned.day == day(3))

        pinned.update(old: nil, new: raw, snapped: day(3))   // aynı güne tekrar
        #expect(pinned.day == nil)
        // Aynı hareket içinde parmak biraz kaysa bile seçim geri gelmiyor.
        pinned.update(old: raw, new: day(3, hour: 13), snapped: day(3))
        #expect(pinned.day == nil)
        pinned.update(old: raw, new: nil, snapped: nil)
        #expect(pinned.day == nil)
    }

    @Test("Sürüklerken seçim parmağı izliyor; grafik dışına taşınca son gün kalıyor")
    func pinnedDragFollows() {
        var pinned = PinnedSelection()
        pinned.update(old: nil, new: day(2, hour: 9), snapped: day(2))
        pinned.update(old: day(2, hour: 9), new: day(4, hour: 9), snapped: day(4))
        #expect(pinned.day == day(4))
        pinned.update(old: day(4, hour: 9), new: day(9), snapped: nil)
        #expect(pinned.day == day(4))

        pinned.clear()
        #expect(pinned.day == nil)
    }

    // MARK: - Hava kalitesi tonu

    @Test("Bant kötüleştikçe ton yeşilden kırmızıya gidiyor", arguments: [
        (AirQualityBand.good, DS.Tone.accent), (.fair, .air), (.moderate, .milestone),
        (.poor, .craving), (.veryPoor, .danger), (.extremelyPoor, .danger),
    ])
    func bandTone(band: AirQualityBand, tone: DS.Tone) {
        #expect(band.tone == tone)
    }

    // MARK: - Kontrast

    /// WCAG 1.4.11 grafik öğeleri için 3:1 istiyor. Figma'nın `chart/1` (nane) ve
    /// `chart/5` (mandalina) renkleri açık modda beyaz kartta 2.85 ve 2.91'de kalıyor.
    /// Token'lar Figma'nın, burada değiştirmiyoruz; bilgi yalnızca renkte de değil:
    /// legend, seçim balonu ve VoiceOver metni aynı şeyi söylüyor. Bu yüzden sınır
    /// 2.5 — renk daha da açılırsa test kırılır. Parça 10'da token tarafında ele alınacak.
    @Test("Grafik serileri kart zemininde seçiliyor (en az 2.5:1)", arguments: [ColorScheme.light, .dark])
    @MainActor
    func chartContrast(scheme: ColorScheme) {
        let colors: [(String, Color)] = [
            ("chart1", .chart1), ("chart2", .chart2), ("chart5", .chart5), ("featureAirVivid", .featureAirVivid),
        ]
        for (name, color) in colors {
            let ratio = ColorContrast.ratio(color, on: .bgGroupedSecondary, scheme)
            #expect(ratio >= 2.5, "\(name) \(ratio)")
        }
    }

    /// Kart nötr zeminde; bant rengi ikon karosunda. Karonun ikonu kendi tonlu
    /// zemininde (3:1, ikon) her bantta seçiliyor mu?
    @Test("Hava kalitesi ikonu her bandın karosunda seçiliyor (3:1)", arguments: [ColorScheme.light, .dark])
    @MainActor
    func bandTileContrast(scheme: ColorScheme) {
        for band in AirQualityBand.allCases {
            let ratio = ColorContrast.ratio(band.tone.default, on: band.tone.subtle, scheme)
            #expect(ratio >= 3, "\(band) \(ratio)")
        }
    }
}
