//
//  CardSurface.swift
//  Smokeless
//

import SwiftUI

/// Kart yüzeyi: Figma › Lists & Cards. `bgGrouped` üstünde `bgGroupedSecondary`,
/// köşe 20, gölge Elevation/1; iOS 26'da Liquid Glass.
///
/// `TabBarChrome` ile aynı desen — sürüm dallanması `ViewModifier`'ın içinde,
/// sarılan içerik bir kez yazılıyor ve kimliği bozulmuyor.
///
/// Yüzey yalnızca zemin; iç boşluk (`DS.Layout.cardPadding`) çağıranın işi. Cam,
/// arkasındaki içeriği kırıp gösterdiği için öne çıkan kartlara yakışıyor; gruplu
/// liste satırlarında kullanılmıyor, orada `List`'in kendi zemini var.
struct CardSurface: ViewModifier {
    var cornerRadius: CGFloat = DS.Radius.lg

    func body(content: Content) -> some View {
        if #available(iOS 26.0, *) {
            content.glassEffect(.regular, in: .rect(cornerRadius: cornerRadius))
        } else {
            content.background {
                RoundedRectangle(cornerRadius: cornerRadius)
                    .fill(.bgGroupedSecondary)
                    .elevation(.card)
            }
        }
    }
}

extension View {
    /// `.modifier(CardSurface())` yerine okunur çağrı — Apple'ın kendi
    /// modifier'larının da perde arkasındaki hâli bu.
    func cardSurface(cornerRadius: CGFloat = DS.Radius.lg) -> some View {
        modifier(CardSurface(cornerRadius: cornerRadius))
    }
}

#Preview("Kart") {
    LightDarkPreview {
        VStack(alignment: .leading, spacing: DS.Space.xs) {
            Text("Kilometre taşları")
                .font(.headline)
            Text("Sıradaki: 1 hafta")
                .font(.subheadline)
                .foregroundStyle(.labelSecondary)
        }
        .foregroundStyle(.labelPrimary)
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(DS.Layout.cardPadding)
        .cardSurface()
    }
}
