//
//  ColorContrast.swift
//  SmokelessTests
//

import SwiftUI

/// WCAG kontrast oranı: renkleri uygulamanın gördüğü gibi (`Color.resolve`) ölçer.
/// Gövde metni 4.5:1, kalın/büyük metin ve ikonlar 3:1.
enum ColorContrast {
    @MainActor
    static func ratio(_ foreground: Color, on background: Color, _ scheme: ColorScheme) -> Double {
        var environment = EnvironmentValues()
        environment.colorScheme = scheme
        let a = luminance(foreground.resolve(in: environment))
        let b = luminance(background.resolve(in: environment))
        return (max(a, b) + 0.05) / (min(a, b) + 0.05)
    }

    /// WCAG göreli parlaklığı. `Color.Resolved`'ın `linear*` bileşenlerinde gamma
    /// zaten açılmış; doğrudan ağırlıklandırılıyor.
    private static func luminance(_ color: Color.Resolved) -> Double {
        0.2126 * Double(color.linearRed)
            + 0.7152 * Double(color.linearGreen)
            + 0.0722 * Double(color.linearBlue)
    }
}
