//
//  PressableButtonStyle.swift
//  Smokeless
//
//  Created by Baran Göcen on 8.12.2026.
//

import SwiftUI

/// Kartlar ve büyük butonlar için basma tepkisi: basılıyken %4 küçülür, bırakınca
/// `DS.Motion.snappy` ile yerine döner. Reduce Motion'da küçülmek yerine hafifçe solar.
///
/// Basış 150 ms içinde görünür (`DS.Motion.tapMax`), bırakış biraz daha yumuşak.
/// Haptic yok: haptic durumu onaylar ("Direndim" kaydedildi), her dokunuşu değil.
///
/// Sistem buton stilleri (`.borderedProminent`, `.bordered`) kendi basma tepkisini
/// çiziyor; bu stil onlar için değil, özel çizilmiş yüzeyler için:
///
/// ```swift
/// NavigationLink(value: TodayRoute.airQuality) { AirQualityCard() }
///     .buttonStyle(.pressable)
/// ```
struct PressableButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            // Kartın boşluklarına dokununca da basılsın.
            .contentShape(.rect)
            .modifier(MotionEffect.press(configuration.isPressed))
            .animation(
                configuration.isPressed ? .snappy(duration: DS.Motion.tapMax) : DS.Motion.snappy,
                value: configuration.isPressed
            )
    }
}

extension ButtonStyle where Self == PressableButtonStyle {
    /// Kartlar ve büyük butonlar için basma tepkisi.
    static var pressable: PressableButtonStyle { PressableButtonStyle() }
}

#Preview("Basma tepkisi") {
    Button {} label: {
        HStack {
            Label("Hava kalitesi", systemImage: "aqi.medium")
                .font(.headline)
            Spacer()
            Image(systemName: "chevron.right")
                .foregroundStyle(.labelTertiary)
        }
        .foregroundStyle(.labelPrimary)
        .padding(DS.Layout.cardPadding)
        .background {
            RoundedRectangle(cornerRadius: DS.Radius.lg)
                .fill(.bgGroupedSecondary)
                .elevation(.card)
        }
    }
    .buttonStyle(.pressable)
    .padding(DS.Layout.screenMargin)
    .frame(maxHeight: .infinity)
    .background(.bgGrouped)
}
