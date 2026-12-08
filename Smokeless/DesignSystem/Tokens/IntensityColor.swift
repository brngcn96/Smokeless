//
//  IntensityColor.swift
//  Smokeless
//
//  Created by Baran Göcen on 8.12.2026.
//

import SwiftUI

/// İstek şiddetinin rengi: 1 nane, orta mandalina, 10 kiraz; aradaki değerler iki
/// komşu rengin karışımı. Slider'ın tint'i ve "7/10" etiketi bu renkle çizilir.
///
/// Saf kısım hangi iki rengin ne oranda karışacağını söylüyor; renge çevirmek
/// SwiftUI'ın işi (`Color.mix`, iOS 18). Renkler token olduğu için Light ve Dark'ta
/// kendi değerleriyle karışıyorlar.
nonisolated enum IntensityScale {
    enum Stop: Equatable, Sendable {
        /// Nane — `accentDefault`.
        case calm
        /// Mandalina — `featureCravingDefault`.
        case rising
        /// Kiraz — `statusDanger`.
        case peak
    }

    struct Mix: Equatable, Sendable {
        let from: Stop
        let to: Stop
        /// 0: tamamen `from`, 1: tamamen `to`.
        let fraction: Double
    }

    /// Aralık dışı değerler uca sabitlenir.
    static func mix(for intensity: Int) -> Mix {
        let range = CravingDraft.intensityRange
        let clamped = min(max(intensity, range.lowerBound), range.upperBound)
        // 1…10 → 0…1
        let position = Double(clamped - range.lowerBound)
            / Double(range.upperBound - range.lowerBound)
        if position <= 0.5 {
            return Mix(from: .calm, to: .rising, fraction: position / 0.5)
        } else {
            return Mix(from: .rising, to: .peak, fraction: (position - 0.5) / 0.5)
        }
    }
}

extension Color {
    /// İstek şiddetinin rengi (1–10).
    static func intensity(_ value: Int) -> Color {
        let mix = IntensityScale.mix(for: value)
        return Color(mix.from).mix(with: Color(mix.to), by: mix.fraction)
    }

    private init(_ stop: IntensityScale.Stop) {
        switch stop {
        case .calm: self = .accentDefault
        case .rising: self = .featureCravingDefault
        case .peak: self = .statusDanger
        }
    }
}

#Preview("Şiddet rengi") {
    @Previewable @State var value = 5.0

    VStack(alignment: .leading, spacing: DS.Space.md) {
        HStack(alignment: .firstTextBaseline) {
            Text("Şiddet")
                .font(.headline)
            Spacer()
            Text("\(Int(value))/10")
                .font(.roundedStat)
                .foregroundStyle(Color.intensity(Int(value)))
                .numericRoll(value)
        }
        Slider(value: $value, in: 1...10, step: 1)
            .tint(Color.intensity(Int(value)))
            .sensoryFeedback(.intensityStep, trigger: value)
        HStack(spacing: DS.Space.twoXS) {
            ForEach(CravingDraft.intensityRange, id: \.self) { level in
                RoundedRectangle(cornerRadius: DS.Radius.xs)
                    .fill(Color.intensity(level))
                    .frame(height: DS.Space.xl)
            }
        }
    }
    .foregroundStyle(.labelPrimary)
    .padding(DS.Layout.cardPadding)
    .background(.bgGroupedSecondary, in: .rect(cornerRadius: DS.Radius.lg))
    .padding(DS.Layout.screenMargin)
    .frame(maxHeight: .infinity)
    .background(.bgGrouped)
}
