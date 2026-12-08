//
//  Untitled.swift
//  Smokeless
//
//  Created by Baran Göcen on 8.12.2026.
//

import SwiftUI

/// SF Pro Rounded stilleri: Figma › Foundations › Tipografi, "Rounded/*".
///
/// Arayüzün geri kalanı doğrudan sistem text style'larıyla yazılıyor: Figma'daki
/// "iOS/Body" → `.font(.body)`, "iOS/Headline" → `.font(.headline)`. Burada yalnızca
/// rakamlar ve oyunsu anlar için Rounded aile var. Her biri bir sistem text style'ına
/// bağlı, bu yüzden Dynamic Type ile kendiliğinden büyüyüp küçülüyor.
///
/// Figma'da vekil font Nunito; uygulamada sistem fontu, gömülü font yok.
/// Ağırlıklar: ExtraBold (800) → `.heavy`, Bold (700) → `.bold`.
extension Font {
    /// Rounded/Title · 28 — kart içindeki büyük rakam ("3 gün").
    static let roundedTitle = Font.system(.title, design: .rounded, weight: .heavy)
    /// Rounded/Stat · 22 — istatistik değeri ("₺1.240", "86").
    static let roundedStat = Font.system(.title2, design: .rounded, weight: .heavy)
    /// Rounded/Title 3 · 20 — maskotun konuşma balonu.
    static let roundedTitle3 = Font.system(.title3, design: .rounded, weight: .bold)
    /// Rounded/Label · 15 — ilerleme yüzdesi ("%72 tamamlandı").
    static let roundedLabel = Font.system(.subheadline, design: .rounded, weight: .bold)
    /// Rounded/Caption · 12 — rozet ve eyebrow.
    static let roundedCaption = Font.system(.caption, design: .rounded, weight: .heavy)
}

/// Sistemde karşılığı olan text style'ı bulunmayan iki büyük boyut.
enum RoundedDisplayStyle {
    /// Rounded/Counter · 64 — Bugün'deki canlı sayaç.
    case counter
    /// Rounded/Display · 40 — onboarding ve kutlama başlığı.
    case display

    var baseSize: CGFloat {
        switch self {
        case .counter: 64
        case .display: 40
        }
    }

    /// Figma'daki harf aralığı. Sayaçta rakamlar biraz sıkışık.
    var tracking: CGFloat {
        switch self {
        case .counter: -0.5
        case .display: 0
        }
    }
}

/// `@ScaledMetric` sabit bir boyutu kullanıcının yazı boyutu ayarıyla ölçekliyor;
/// `relativeTo:` hangi text style'ın büyüme eğrisini izleyeceğini söylüyor. 64 pt
/// varsayılan boyutta 64, en büyük erişilebilirlik boyutunda çok daha büyük.
private struct RoundedDisplayFont: ViewModifier {
    let style: RoundedDisplayStyle
    @ScaledMetric private var size: CGFloat

    init(style: RoundedDisplayStyle) {
        self.style = style
        _size = ScaledMetric(wrappedValue: style.baseSize, relativeTo: .largeTitle)
    }

    func body(content: Content) -> some View {
        content
            .font(.system(size: size, weight: .heavy, design: .rounded))
            // Saniye değişince rakamların genişliği oynamasın, metin zıplamasın.
            .monospacedDigit()
            .tracking(style.tracking)
    }
}

extension View {
    /// Sayaç ve ekran başlığı için ölçeklenen Rounded font.
    func roundedFont(_ style: RoundedDisplayStyle) -> some View {
        modifier(RoundedDisplayFont(style: style))
    }
}

#Preview("Rounded stiller") {
    VStack(alignment: .leading, spacing: DS.Space.sm) {
        Text("2g 4s 31d").roundedFont(.counter)
        Text("Harika gidiyorsun!").roundedFont(.display)
        Text("3 gün").font(.roundedTitle)
        Text("₺1.240").font(.roundedStat)
        Text("Bir nefes alalım").font(.roundedTitle3)
        Text("%72 tamamlandı").font(.roundedLabel)
        Text("YENİ").font(.roundedCaption)
    }
    .foregroundStyle(.labelPrimary)
    .padding(DS.Layout.screenMargin)
}
