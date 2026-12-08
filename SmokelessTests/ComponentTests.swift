//
//  ComponentTests.swift
//  SmokelessTests
//

import Testing
import SwiftUI
@testable import Smokeless

/// Faz 10 Parça 3: temel bileşenlerin renk çiftleri ve ölçüleri. Görünüm testi yok;
/// bileşenin kullandığı token çiftleri her iki modda WCAG eşiğinde mi, ona bakılıyor.
@Suite("Bileşenler")
struct ComponentTests {

    // MARK: - Butonlar

    /// Filled ve Tinted gövde metni gibi 4.5:1. Gray (Light 3.91) ve Destructive
    /// (Light 4.21) kalın etiketle 3:1 — Faz 10 kontrast istisnaları.
    @Test("Buton yazıları zeminlerinde okunuyor", arguments: [ColorScheme.light, .dark])
    @MainActor
    func buttonContrast(_ scheme: ColorScheme) {
        let cases: [(name: String, kind: DSButtonStyle.Kind, isDestructive: Bool, minimum: Double)] = [
            ("Filled", .filled, false, 4.5),
            ("Tinted", .tinted, false, 4.5),
            ("Gray", .gray, false, 3),
            ("Destructive", .tinted, true, 3),
        ]
        for item in cases {
            let colors = DSButtonStyle.colors(item.kind, isDestructive: item.isDestructive)
            let ratio = ColorContrast.ratio(colors.foreground, on: colors.background, scheme)
            #expect(ratio >= item.minimum, "\(item.name), \(scheme): \(ratio)")
        }
    }

    @Test("Destructive her stilde aynı görünüyor")
    @MainActor
    func destructiveIgnoresKind() {
        let filled = DSButtonStyle.colors(.filled, isDestructive: true)
        for kind in [DSButtonStyle.Kind.tinted, .gray] {
            #expect(DSButtonStyle.colors(kind, isDestructive: true) == filled)
        }
    }

    // MARK: - Tonlar

    /// Rozet, icon tile, seçili chip ve banner hep `subtle` zeminde: yazı `onSubtle`
    /// 4.5:1, ikon `default` 3:1. Danger rozeti kalın yazıyla 3:1 (Light 4.21).
    @Test("Tonlu zeminde yazı ve ikon okunuyor", arguments: [ColorScheme.light, .dark])
    @MainActor
    func toneContrast(_ scheme: ColorScheme) {
        for tone in DS.Tone.allCases {
            let text = ColorContrast.ratio(tone.onSubtle, on: tone.subtle, scheme)
            let textMinimum = tone == .danger ? 3 : 4.5
            #expect(text >= textMinimum, "\(tone) yazı, \(scheme): \(text)")

            let icon = ColorContrast.ratio(tone.default, on: tone.subtle, scheme)
            #expect(icon >= 3, "\(tone) ikon, \(scheme): \(icon)")
        }
    }

    @Test("Seçili olmayan chip gri zeminde okunuyor", arguments: [ColorScheme.light, .dark])
    @MainActor
    func chipDefaultContrast(_ scheme: ColorScheme) {
        let label = ColorContrast.ratio(.labelPrimary, on: .fillSecondary, scheme)
        #expect(label >= 4.5, "etiket, \(scheme): \(label)")
        let icon = ColorContrast.ratio(.labelSecondary, on: .fillSecondary, scheme)
        #expect(icon >= 3, "ikon, \(scheme): \(icon)")
    }

    /// Banner'da başlık ve mesaj nötr renkte ama zemin tonlu; kapatma ikonu çalışan
    /// bir kontrol, o da 3:1 istiyor (Figma'daki labelTertiary bu yüzden değişti).
    @Test("Banner yazıları tonlu zeminde okunuyor", arguments: [ColorScheme.light, .dark])
    @MainActor
    func bannerContrast(_ scheme: ColorScheme) {
        for kind in [Banner.Kind.info, .warning, .success] {
            let background = kind.tone.subtle
            for (role, color) in [("başlık", Color.labelPrimary), ("mesaj", .labelSecondary), ("eylem", kind.tone.onSubtle)] {
                let ratio = ColorContrast.ratio(color, on: background, scheme)
                #expect(ratio >= 4.5, "\(kind) \(role), \(scheme): \(ratio)")
            }
            let close = ColorContrast.ratio(.labelSecondary, on: background, scheme)
            #expect(close >= 3, "\(kind) kapat, \(scheme): \(close)")
        }
    }

    /// "İstek geldi" yarı kalın ve 15 pt: beyaz zeminde 4.5:1. Krem gruplu zeminde
    /// Light 4.29; renkli kalın metnin bilinen istisnası (3:1).
    @Test("\"İstek geldi\" zeminlerinde okunuyor", arguments: [ColorScheme.light, .dark])
    @MainActor
    func cravingButtonContrast(_ scheme: ColorScheme) {
        let primary = ColorContrast.ratio(.featureCravingDefault, on: .bgPrimary, scheme)
        #expect(primary >= 4.5, "bgPrimary, \(scheme): \(primary)")
        let grouped = ColorContrast.ratio(.featureCravingDefault, on: .bgGrouped, scheme)
        #expect(grouped >= 3, "bgGrouped, \(scheme): \(grouped)")
    }

    // MARK: - Ölçüler

    @Test("Icon tile ölçüleri Figma'yla aynı")
    @MainActor
    func iconTileSizes() {
        let sizes: [(IconTile.Size, side: CGFloat, radius: CGFloat, symbol: CGFloat)] = [
            (.small, 28, 6, 16),
            (.medium, 36, 10, 20),
            (.large, 48, 14, 24),
        ]
        for (size, side, radius, symbol) in sizes {
            #expect(size.side == side)
            #expect(size.cornerRadius == radius)
            #expect(size.symbolSize == symbol)
        }
    }

    /// Figma'da iç yarıçap dış yarıçapın %78'i.
    @Test("Halka kalınlığı çapın %11'i")
    func ringLineWidth() {
        #expect(abs(ProgressFraction.ringLineWidth(side: 64) - 7.04) < 0.001)
        #expect(abs(ProgressFraction.ringLineWidth(side: 120) - 13.2) < 0.001)
    }

    @Test(
        "İlerleme 0…1 aralığına sabitleniyor",
        arguments: [(-0.2, 0.0), (0, 0), (0.42, 0.42), (1, 1), (1.7, 1)]
    )
    func progressClamping(input: Double, expected: Double) {
        #expect(ProgressFraction.clamped(input) == expected)
    }

    @Test("İlerleme yüzdesi aşağı yuvarlanıyor: %99,6 → %99, yalnızca 1 → %100")
    func progressPercentRoundsDown() {
        let tr = Locale(identifier: "tr_TR")
        let text = { ProgressFraction.format.locale(tr).format($0) }
        #expect(text(0.996).contains("99"))
        #expect(!text(0.999).contains("100"))
        #expect(text(1).contains("100"))
        #expect(text(0.42).contains("42"))
    }
}
