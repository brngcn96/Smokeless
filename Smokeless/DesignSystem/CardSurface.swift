//
//  Untitled.swift
//  Smokeless
//
//  Created by barangocen on 9.09.2026.
//

import SwiftUI

/// Kart yüzeyi: iOS 26'da cam, öncesinde düz zemin.
///
/// `TabBarChrome` ile aynı desen — sürüm dallanması `ViewModifier`'ın içinde,
/// sarılan içerik bir kez yazılıyor ve kimliği bozulmuyor.
///
/// **Camı her karta uygulamıyoruz.** Liquid Glass, arkasındaki içeriği kırıp
/// gösterdiği için *yüzen* öğelerde anlamlı: sayaç kartı gibi öne çıkması gereken
/// bir yüzeyde iyi, gruplanmış liste satırlarında sadece okunabilirliği düşürür.
struct CardSurface: ViewModifier {
    var cornerRadius: CGFloat = 20

    func body(content: Content) -> some View {
        if #available(iOS 26.0, *) {
            content.glassEffect(.regular, in: .rect(cornerRadius: cornerRadius))
        } else {
            content.background(.background, in: .rect(cornerRadius: cornerRadius))
        }
    }
}

extension View {
    /// `.modifier(CardSurface())` yerine okunur çağrı — Apple'ın kendi
    /// modifier'larının da perde arkasındaki hâli bu.
    func cardSurface(cornerRadius: CGFloat = 20) -> some View {
        modifier(CardSurface(cornerRadius: cornerRadius))
    }
}
