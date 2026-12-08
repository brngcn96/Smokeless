//
//  AppIconArtwork.swift
//  Smokeless
//

import SwiftUI

/// Uygulama ikonunun kaynağı: Pofi, uygulamanın nane zemininde.
///
/// İkon PNG'si elle çizilmiyor, bu view'dan üretiliyor (`ImageRenderer`, testte —
/// bkz. `AppIconRenderTests`). Böylece maskot değişince ikon da aynı çizimden yeniden
/// üretilebiliyor, iki ayrı kopya ayrışmıyor.
///
/// - Light ve Dark aynı view: renkler asset kataloğundan geliyor, `colorScheme`'e
///   göre kendiliğinden koyulaşıyor.
/// - Tinted (iOS 18): sistem ikonun **parlaklığını** alıp kullanıcının seçtiği renge
///   boyuyor. Bu yüzden siyah zemin üstünde gri tonlu Pofi; renk bilgisi kullanılmıyor.
///
/// Köşeler kare: yuvarlatmayı (squircle maskesi) sistem yapıyor. Pofi kenarlardan
/// uzak duruyor ki maske ve ana ekrandaki küçük boyutlar onu kesmesin.
struct AppIconArtwork: View {
    enum Variant { case standard, tinted }

    var variant: Variant = .standard
    /// Tasarım 1024 pt kare üstünde; her şey buna oranlanıyor.
    var side: CGFloat = 1024

    private var k: CGFloat { side / 1024 }

    var body: some View {
        ZStack {
            background
            if variant == .standard {
                // Sayaç kartındaki dekor dairesinin ikondaki karşılığı: zemine derinlik.
                Circle()
                    .fill(.accentVivid.opacity(0.16))
                    .frame(width: 760 * k, height: 760 * k)
                    .offset(x: 300 * k, y: -330 * k)
            }
            // 860/1024: ana ekranda Pofi karenin ~üçte ikisini kaplıyor (Apple'ın ikon
            // ızgarasındaki ana şekil oranı). 700'de diğer ikonların yanında küçük kalıyordu.
            Pofi(mood: .happy, size: 860 * k, breathes: false)
                .offset(y: 40 * k)
                .modifier(TintedFigure(isActive: variant == .tinted))
        }
        .frame(width: side, height: side)
        .clipped()
    }

    @ViewBuilder
    private var background: some View {
        switch variant {
        case .standard:
            LinearGradient(
                colors: [.accentSubtle, .accentSubtle.mix(with: .accentVivid, by: 0.28)],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
        case .tinted:
            Color.black
        }
    }
}

/// Tinted ikonda Pofi gri tonlu ve biraz aydınlatılmış: sistem en parlak yerlere
/// rengi en güçlü uyguluyor; koyu pembe tonlar aksi hâlde siyaha yakın kalıp
/// zeminde kayboluyordu.
private struct TintedFigure: ViewModifier {
    let isActive: Bool

    func body(content: Content) -> some View {
        if isActive {
            content.grayscale(1).brightness(0.18).contrast(1.15)
        } else {
            content
        }
    }
}

#Preview("Light · Dark · Tinted") {
    HStack(spacing: 24) {
        AppIconArtwork(side: 180)
            .clipShape(.rect(cornerRadius: 40, style: .continuous))
        AppIconArtwork(side: 180)
            .environment(\.colorScheme, .dark)
            .clipShape(.rect(cornerRadius: 40, style: .continuous))
        AppIconArtwork(variant: .tinted, side: 180)
            .environment(\.colorScheme, .dark)
            .clipShape(.rect(cornerRadius: 40, style: .continuous))
    }
    .padding()
}
