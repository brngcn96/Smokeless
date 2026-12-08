//
//  DesignTokenTests.swift
//  SmokelessTests
//

import Testing
import UIKit
@testable import Smokeless

/// Tasarım sisteminin token'ları Figma'yla aynı mı ve okunabilir mi?
///
/// Renkler Asset Catalog'dan, uygulamanın kendi bundle'ından okunuyor; testler
/// uygulamanın içinde koştuğu için `Bundle.main` uygulamanın kendisi.
@Suite("Tasarım token'ları")
struct DesignTokenTests {

    // MARK: - Veri

    /// Bir semantic renk ve Figma'daki değerleri ("Color" ve "Color Dark"
    /// koleksiyonları, Foundations › Renkler tablosu).
    struct Token: Sendable, CustomTestStringConvertible {
        let name: String
        let light: String
        let dark: String

        init(_ name: String, light: String, dark: String) {
            self.name = name
            self.light = light
            self.dark = dark
        }

        var testDescription: String { name }
    }

    /// 49 token'ın 48'i. `bgScrim` yarı saydam olduğu için ayrı testte.
    static let tokens: [Token] = [
        Token("bgPrimary", light: "FFFFFF", dark: "000000"),
        Token("bgSecondary", light: "F5F4EF", dark: "1E1E1D"),
        Token("bgTertiary", light: "FFFFFF", dark: "2C2C2A"),
        Token("bgGrouped", light: "F5F4EF", dark: "000000"),
        Token("bgGroupedSecondary", light: "FFFFFF", dark: "1E1E1D"),
        Token("bgGroupedTertiary", light: "F5F4EF", dark: "2C2C2A"),
        Token("labelPrimary", light: "0E0E0D", dark: "FFFFFF"),
        Token("labelSecondary", light: "68675F", dark: "BDBCB5"),
        Token("labelTertiary", light: "93928C", dark: "68675F"),
        Token("labelQuaternary", light: "BDBCB5", dark: "52514C"),
        Token("labelOnAccent", light: "FFFFFF", dark: "0E0E0D"),
        Token("fillPrimary", light: "D9D8D1", dark: "3D3C39"),
        Token("fillSecondary", light: "EBEAE4", dark: "2C2C2A"),
        Token("fillTertiary", light: "F5F4EF", dark: "1E1E1D"),
        Token("separatorDefault", light: "D9D8D1", dark: "3D3C39"),
        Token("separatorSubtle", light: "EBEAE4", dark: "2C2C2A"),
        Token("accentDefault", light: "0B8459", dark: "3CC891"),
        Token("accentPressed", light: "0A6B49", dark: "6EDCAE"),
        Token("accentSubtle", light: "D0F5E4", dark: "0A4535"),
        Token("accentOnSubtle", light: "0A6B49", dark: "A3EBCB"),
        Token("accentVivid", light: "1AAE78", dark: "3CC891"),
        Token("featureCravingDefault", light: "C2500C", dark: "FF8D3D"),
        Token("featureCravingSubtle", light: "FFE4CC", dark: "5C2708"),
        Token("featureCravingOnSubtle", light: "A3430B", dark: "FFC999"),
        Token("featureCravingVivid", light: "F5701A", dark: "FF8D3D"),
        Token("featureMilestoneDefault", light: "8F5E00", dark: "FFD452"),
        Token("featureMilestoneSubtle", light: "FFF0BF", dark: "573A00"),
        Token("featureMilestoneOnSubtle", light: "8F5E00", dark: "FFE38A"),
        Token("featureMilestoneVivid", light: "FFC526", dark: "FFC526"),
        Token("featureAirDefault", light: "186CC4", dark: "4AA5FA"),
        Token("featureAirSubtle", light: "D6ECFF", dark: "10365F"),
        Token("featureAirOnSubtle", light: "14569C", dark: "ADD8FF"),
        Token("featureAirVivid", light: "2588EB", dark: "4AA5FA"),
        Token("featureJournalDefault", light: "6A3FD4", dark: "9C7CFA"),
        Token("featureJournalSubtle", light: "E9E2FF", dark: "33216A"),
        Token("featureJournalOnSubtle", light: "5531AB", dark: "D4C6FF"),
        Token("featureJournalVivid", light: "8158EE", dark: "9C7CFA"),
        Token("statusSuccess", light: "0B8459", dark: "3CC891"),
        Token("statusWarning", light: "8F5E00", dark: "FFD452"),
        Token("statusDanger", light: "CC2424", dark: "FF5C5C"),
        Token("statusDangerSubtle", light: "FFD9D9", dark: "5C1212"),
        Token("statusInfo", light: "186CC4", dark: "4AA5FA"),
        Token("chart1", light: "1AAE78", dark: "3CC891"),
        Token("chart2", light: "2588EB", dark: "4AA5FA"),
        Token("chart3", light: "8158EE", dark: "9C7CFA"),
        Token("chart4", light: "F5AF00", dark: "FFC526"),
        Token("chart5", light: "F5701A", dark: "FF8D3D"),
        Token("chart6", light: "FF5C5C", dark: "FF5C5C"),
    ]

    enum Mode: String, CaseIterable, Sendable {
        case light, dark

        var style: UIUserInterfaceStyle { self == .light ? .light : .dark }
    }

    // MARK: - Yardımcılar

    private func color(_ name: String, _ mode: Mode) throws -> UIColor {
        let traits = UITraitCollection(userInterfaceStyle: mode.style)
        let color = try #require(
            UIColor(named: name, in: .main, compatibleWith: traits),
            "Asset Catalog'da \(name) yok"
        )
        return color.resolvedColor(with: traits)
    }

    private func rgba(_ color: UIColor) -> (r: Double, g: Double, b: Double, a: Double) {
        var r: CGFloat = 0, g: CGFloat = 0, b: CGFloat = 0, a: CGFloat = 0
        color.getRed(&r, green: &g, blue: &b, alpha: &a)
        return (Double(r), Double(g), Double(b), Double(a))
    }

    private func hex(_ color: UIColor) -> String {
        let c = rgba(color)
        return String(
            format: "%02X%02X%02X",
            Int((c.r * 255).rounded()), Int((c.g * 255).rounded()), Int((c.b * 255).rounded())
        )
    }

    /// WCAG 2 bağıl parlaklık.
    private func luminance(_ color: UIColor) -> Double {
        let c = rgba(color)
        func channel(_ v: Double) -> Double {
            v <= 0.04045 ? v / 12.92 : pow((v + 0.055) / 1.055, 2.4)
        }
        return 0.2126 * channel(c.r) + 0.7152 * channel(c.g) + 0.0722 * channel(c.b)
    }

    /// WCAG 2 kontrast oranı: 1 (aynı renk) ile 21 (siyah-beyaz) arası.
    private func contrast(_ foreground: String, on background: String, _ mode: Mode) throws -> Double {
        let a = luminance(try color(foreground, mode))
        let b = luminance(try color(background, mode))
        return (max(a, b) + 0.05) / (min(a, b) + 0.05)
    }

    /// Bir grup ön plan renginin bir grup zemin üstünde en az `minimum` kontrast
    /// verdiğini kontrol eder; geçmeyen her çifti ayrı ayrı bildirir.
    private func expectContrast(
        _ foregrounds: [String], on backgrounds: [String], _ mode: Mode, atLeast minimum: Double
    ) throws {
        for foreground in foregrounds {
            for background in backgrounds {
                let ratio = try contrast(foreground, on: background, mode)
                #expect(
                    ratio >= minimum,
                    "\(foreground) / \(background) (\(mode.rawValue)): \(String(format: "%.2f", ratio)) < \(minimum)"
                )
            }
        }
    }

    // MARK: - Değerler

    @Test("Renk Figma'daki Light ve Dark değerinde", arguments: tokens)
    func tokenMatchesFigma(_ token: Token) throws {
        #expect(hex(try color(token.name, .light)) == token.light)
        #expect(hex(try color(token.name, .dark)) == token.dark)
        #expect(rgba(try color(token.name, .light)).a == 1)
    }

    @Test("Scrim yarı saydam siyah; koyu modda daha koyu")
    func scrim() throws {
        #expect(hex(try color("bgScrim", .light)) == "000000")
        #expect(abs(rgba(try color("bgScrim", .light)).a - 0.4) < 0.01)
        #expect(abs(rgba(try color("bgScrim", .dark)).a - 0.6) < 0.01)
    }

    @Test("Uygulamanın tint rengi (AccentColor) accent/default ile aynı", arguments: Mode.allCases)
    func accentColorMatchesToken(_ mode: Mode) throws {
        #expect(hex(try color("AccentColor", mode)) == hex(try color("accentDefault", mode)))
    }

    // MARK: - Kontrast (WCAG AA)

    /// Bütün yüzeyler: ekran zemini, kartlar, gömülü alanlar.
    static let surfaces = [
        "bgPrimary", "bgSecondary", "bgGrouped", "bgGroupedSecondary", "bgGroupedTertiary",
    ]
    /// Kart ve hücre yüzeyleri. Renkli metin yalnızca bunların üstünde.
    static let cardSurfaces = ["bgPrimary", "bgGroupedSecondary"]
    /// Renkli metin ve ikon token'ları: link, durum, özellik renkleri.
    static let coloredText = [
        "accentDefault", "statusSuccess", "statusWarning", "statusDanger", "statusInfo",
        "featureCravingDefault", "featureMilestoneDefault", "featureAirDefault",
        "featureJournalDefault",
    ]
    static let features = ["accent", "featureCraving", "featureMilestone", "featureAir", "featureJournal"]

    @Test("Ana ve ikincil metin her yüzeyde en az 4.5:1", arguments: Mode.allCases)
    func bodyText(_ mode: Mode) throws {
        try expectContrast(["labelPrimary", "labelSecondary"], on: Self.surfaces, mode, atLeast: 4.5)
    }

    @Test("Renkli metin kartların üstünde en az 4.5:1", arguments: Mode.allCases)
    func coloredTextOnCards(_ mode: Mode) throws {
        try expectContrast(Self.coloredText, on: Self.cardSurfaces, mode, atLeast: 4.5)
    }

    @Test("Açık zemin üstündeki metin (on-subtle) en az 4.5:1", arguments: Mode.allCases)
    func onSubtleText(_ mode: Mode) throws {
        for feature in Self.features {
            try expectContrast(["\(feature)OnSubtle"], on: ["\(feature)Subtle"], mode, atLeast: 4.5)
        }
    }

    /// WCAG'de büyük ya da kalın metin (14 pt kalın, 18 pt normal ve üstü) ve
    /// ikonlar için eşik 3:1. Bu çiftler yalnızca böyle kullanılıyor:
    /// - Krem ekran zemininde renkli metin: toolbar düğmeleri (17 pt semibold).
    ///   Light'ta 4.28 olduğu için küçük normal metin buraya konmaz.
    /// - Dolu accent butonun etiketi (17 pt semibold).
    /// - Destructive tinted butonun etiketi (Light 4.21).
    /// - Icon tile: açık zeminde özellik renginde ikon.
    @Test("Kalın metin ve ikonlar en az 3:1", arguments: Mode.allCases)
    func largeTextAndIcons(_ mode: Mode) throws {
        try expectContrast(Self.coloredText, on: ["bgGrouped"], mode, atLeast: 3)
        try expectContrast(["labelOnAccent"], on: ["accentDefault"], mode, atLeast: 3)
        try expectContrast(["statusDanger"], on: ["statusDangerSubtle"], mode, atLeast: 3)
        for feature in Self.features {
            try expectContrast(["\(feature)Default"], on: ["\(feature)Subtle"], mode, atLeast: 3)
        }
    }

    // MARK: - Ölçüler

    @Test("Boşluk ölçeği artan sırada ve 4'ün katı (yalnızca 3xs = 2)")
    func spacingScale() {
        let scale = [
            DS.Space.twoXS, DS.Space.xs, DS.Space.sm, DS.Space.md, DS.Space.lg, DS.Space.xl,
            DS.Space.twoXL, DS.Space.threeXL, DS.Space.fourXL, DS.Space.fiveXL,
        ]
        #expect(DS.Space.threeXS == 2)
        #expect(scale == scale.sorted())
        #expect(scale.allSatisfy { $0.truncatingRemainder(dividingBy: 4) == 0 })
        #expect(DS.Layout.screenMargin == DS.Space.md)
        #expect(DS.Layout.sectionGap == DS.Space.xl)
    }

    @Test("Eş merkezli köşe: iç yarıçap = dış − boşluk, en az 6")
    func concentricRadius() {
        #expect(DS.Radius.concentric(outer: DS.Radius.xl, padding: DS.Space.md) == 12)
        #expect(DS.Radius.concentric(outer: DS.Radius.lg, padding: DS.Space.md) == DS.Radius.xs)
        #expect(DS.Radius.concentric(outer: DS.Radius.lg, padding: DS.Space.twoXL) == DS.Radius.xs)
    }

    @Test("Dokunma alanı ve buton yükseklikleri")
    func sizes() {
        #expect(DS.Size.hitTarget == 44)
        #expect(DS.Size.controlMedium == DS.Size.hitTarget)
        #expect([DS.Size.controlSmall, DS.Size.controlMedium, DS.Size.controlLarge] == [32, 44, 52])
    }

    @Test("Gölgeler seviye arttıkça belirginleşiyor")
    func elevationOrder() {
        let levels = DS.Elevation.allCases
        for (lower, higher) in zip(levels, levels.dropFirst()) {
            #expect(lower.far.radius < higher.far.radius)
            #expect(lower.far.opacity < higher.far.opacity)
        }
    }
}
