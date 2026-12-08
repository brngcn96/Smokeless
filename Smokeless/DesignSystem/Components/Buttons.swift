//
//  Buttons.swift
//  Smokeless
//

import SwiftUI

/// Butonlar: Figma › Components › Buttons. Kapsül biçim, üç boyut, beş stil.
///
/// | Figma | SwiftUI |
/// |---|---|
/// | Filled — ekranın tek birincil eylemi | `.buttonStyle(.filled)` |
/// | Tinted — önemli ikincil ("Fotoğraf ekle") | `.buttonStyle(.tinted)` |
/// | Gray — nötr ikincil ("Daha sonra") | `.buttonStyle(.gray)` |
/// | Plain — link, düşük öncelik ("Tümü") | `.buttonStyle(.borderless)` (sistem) |
/// | Destructive — geri alınamaz | `Button(role: .destructive)`, stil fark etmez |
///
/// Boyut `controlSize` ile: `.large` 52 (ekran altı ana eylem), `.regular` 44 (kart
/// içi), `.small` 32 (satır içi). Tam genişlik için etikete `.frame(maxWidth: .infinity)`.
///
/// Sistem stilleri (`.borderedProminent`, `.bordered`) yerine kendi stilimiz: sistem
/// zemini accent'ten saydamlıkla türetiyor, burada her yazı/zemin çifti birebir token
/// ve kontrastı testli. Gray'deki nane yazı Light'ta 3.91; etiket kalın olduğu için
/// 3:1 yetiyor (Faz 10 kontrast kararı).
struct DSButtonStyle: ButtonStyle {
    enum Kind {
        case filled, tinted, gray
    }

    let kind: Kind

    @Environment(\.controlSize) private var controlSize
    @Environment(\.isEnabled) private var isEnabled

    func makeBody(configuration: Configuration) -> some View {
        let colors = Self.colors(kind, isDestructive: configuration.role == .destructive)
        configuration.label
            .font(font)
            .foregroundStyle(isEnabled ? colors.foreground : .labelTertiary)
            .padding(.horizontal, horizontalPadding)
            // Büyük yazı boyutunda etiket kenara yapışmasın.
            .padding(.vertical, DS.Space.twoXS)
            .frame(minHeight: height)
            .background(isEnabled ? colors.background : .fillSecondary, in: .capsule)
            .contentShape(.capsule)
            // Figma: basılıyken %75 opaklık ve hafif küçülme; Reduce Motion'da yalnızca opaklık.
            .modifier(MotionEffect(
                isApplied: configuration.isPressed, scale: 0.97, opacity: 0.75, reducedOpacity: 0.75
            ))
            .animation(
                configuration.isPressed ? .snappy(duration: DS.Motion.tapMax) : DS.Motion.snappy,
                value: configuration.isPressed
            )
    }

    /// Yazı ve zemin. Destructive rolü stilden bağımsız: Figma'da tek bir görünümü var.
    static func colors(_ kind: Kind, isDestructive: Bool) -> (foreground: Color, background: Color) {
        if isDestructive {
            return (.statusDanger, .statusDangerSubtle)
        }
        switch kind {
        case .filled: return (.labelOnAccent, .accentDefault)
        case .tinted: return (.accentOnSubtle, .accentSubtle)
        case .gray: return (.accentDefault, .fillSecondary)
        }
    }

    private var height: CGFloat {
        switch controlSize {
        case .large, .extraLarge: DS.Size.controlLarge
        case .small, .mini: DS.Size.controlSmall
        default: DS.Size.controlMedium
        }
    }

    private var horizontalPadding: CGFloat {
        switch controlSize {
        case .large, .extraLarge: DS.Space.xl
        case .small, .mini: DS.Space.sm
        default: DS.Space.lg
        }
    }

    private var font: Font {
        switch controlSize {
        case .small, .mini: .subheadline.weight(.semibold)
        default: .headline
        }
    }
}

extension ButtonStyle where Self == DSButtonStyle {
    /// Ekranın tek birincil eylemi: nane zemin, beyaz yazı.
    static var filled: DSButtonStyle { DSButtonStyle(kind: .filled) }
    /// Önemli ikincil eylem: açık nane zemin.
    static var tinted: DSButtonStyle { DSButtonStyle(kind: .tinted) }
    /// Nötr ikincil eylem: gri zemin, nane yazı.
    static var gray: DSButtonStyle { DSButtonStyle(kind: .gray) }
}

#Preview("Butonlar") {
    LightDarkPreview {
        VStack(alignment: .leading, spacing: DS.Space.sm) {
            Button {} label: {
                Text("Kaydet").frame(maxWidth: .infinity)
            }
            .buttonStyle(.filled)
            .controlSize(.large)

            HStack(spacing: DS.Space.xs) {
                Button("Fotoğraf ekle", systemImage: "camera.fill") {}
                    .buttonStyle(.tinted)
                Button("Daha sonra") {}
                    .buttonStyle(.gray)
                Button("Tümü") {}
                    .buttonStyle(.borderless)
            }

            HStack(spacing: DS.Space.xs) {
                Button("Kaydı sil", role: .destructive) {}
                    .buttonStyle(.tinted)
                Button("Devam et") {}
                    .buttonStyle(.filled)
                    .disabled(true)
                Button("Küçük") {}
                    .buttonStyle(.tinted)
                    .controlSize(.small)
            }
        }
    }
}
