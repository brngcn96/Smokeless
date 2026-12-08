//
//  Elevation.swift
//  Smokeless
//
//  Created by Baran Göcen on 8.12.2026.
//

import SwiftUI

extension DS {
    /// Gölge seviyeleri: Figma › Effect styles "Elevation/1–3".
    ///
    /// Her seviye iki gölgeden oluşuyor: yakında keskin ve hafif bir gölge, uzakta
    /// geniş ve yumuşak bir gölge. Gölgeler sıcak (ink/950 tabanlı) ve çok soluk.
    /// Koyu modda gölge çizilmiyor, yüzeyleri zemin kontrastı ayırıyor.
    nonisolated enum Elevation: CaseIterable {
        /// Elevation/1 — kartlar, gruplu içerik.
        case card
        /// Elevation/2 — yüzen buton, accessory.
        case floating
        /// Elevation/3 — popover, menü, kutlama kartı.
        case overlay

        struct Shadow: Equatable {
            let opacity: Double
            /// SwiftUI'daki bulanıklık yarıçapı. Figma'daki "blur" değerinin
            /// yarısı: iki araç aynı sayıyı farklı yorumluyor.
            let radius: CGFloat
            let y: CGFloat
        }

        var near: Shadow {
            switch self {
            case .card: Shadow(opacity: 0.04, radius: 1, y: 1)
            case .floating: Shadow(opacity: 0.06, radius: 3, y: 2)
            case .overlay: Shadow(opacity: 0.10, radius: 12, y: 8)
            }
        }

        var far: Shadow {
            switch self {
            case .card: Shadow(opacity: 0.06, radius: 8, y: 4)
            case .floating: Shadow(opacity: 0.12, radius: 14, y: 10)
            case .overlay: Shadow(opacity: 0.16, radius: 32, y: 24)
            }
        }
    }
}

/// Gölgeyi bir yüzeye uygular. İçeriğe değil, zemin şekline uygulanmalı; yoksa
/// metinlerin de gölgesi düşer:
///
/// ```swift
/// .background {
///     RoundedRectangle(cornerRadius: DS.Radius.lg)
///         .fill(.bgGroupedSecondary)
///         .elevation(.card)
/// }
/// ```
private struct ElevationModifier: ViewModifier {
    let level: DS.Elevation
    @Environment(\.colorScheme) private var colorScheme

    /// ink/950. Tasarımda yalnızca semantic renk kullanılıyor; gölge rengi
    /// istisna, çünkü kendisi bir token değil, Figma'daki efektin parçası.
    private static let ink = Color(red: 14 / 255, green: 14 / 255, blue: 13 / 255)

    func body(content: Content) -> some View {
        let isVisible = colorScheme != .dark
        content
            .shadow(
                color: Self.ink.opacity(isVisible ? level.near.opacity : 0),
                radius: level.near.radius, y: level.near.y
            )
            .shadow(
                color: Self.ink.opacity(isVisible ? level.far.opacity : 0),
                radius: level.far.radius, y: level.far.y
            )
    }
}

extension View {
    /// Figma'daki "Elevation/1–3" gölgesi. Koyu modda gölge yok.
    func elevation(_ level: DS.Elevation) -> some View {
        modifier(ElevationModifier(level: level))
    }
}

#Preview("Gölgeler") {
    HStack(spacing: DS.Space.md) {
        ForEach(DS.Elevation.allCases, id: \.self) { level in
            RoundedRectangle(cornerRadius: DS.Radius.lg)
                .fill(.bgGroupedSecondary)
                .elevation(level)
                .frame(width: 96, height: 96)
        }
    }
    .padding(DS.Space.twoXL)
    .background(.bgGrouped)
}
