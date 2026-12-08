//
//  IntensitySlider.swift
//  Smokeless
//

import SwiftUI

/// İstek şiddeti, 1–10. Figma › Controls › Intensity Slider.
///
/// Değer sağ üstte sayıyla, uçlar sözle yazılıyor: renk tek başına anlam taşımıyor.
/// Renk değerle birlikte nane → mandalina → kiraz kayıyor (`Color.intensity`), her
/// adımda hafif bir `.selection` haptic'i.
struct IntensitySlider: View {
    @Binding var value: Int
    var range: ClosedRange<Int> = CravingDraft.intensityRange

    var body: some View {
        let color = Color.intensity(value)

        VStack(alignment: .leading, spacing: DS.Space.sm) {
            HStack(alignment: .firstTextBaseline) {
                Text("Şiddet")
                    .font(.body)
                    .foregroundStyle(.labelPrimary)
                Spacer(minLength: DS.Space.xs)
                Text("\(value) / \(range.upperBound)")
                    .font(.roundedLabel)
                    .monospacedDigit()
                    .foregroundStyle(color)
                    .numericRoll(Double(value))
            }
            .accessibilityHidden(true)

            // `Slider` `Double` istiyor, modelimiz `Int` tutuyor. Aradaki dönüşümü
            // elle kurulmuş bir `Binding` yapıyor.
            Slider(
                value: Binding(
                    get: { Double(value) },
                    set: { value = Int($0.rounded()) }
                ),
                in: Double(range.lowerBound)...Double(range.upperBound),
                step: 1
            )
            .tint(color)
            .accessibilityLabel(Text("Şiddet"))
            .accessibilityValue(Text("\(value) / \(range.upperBound)"))

            HStack {
                Text("Hafif")
                Spacer()
                Text("Çok güçlü")
            }
            .font(.caption)
            // Figma `labelTertiary` diyor; açıklayıcı metin olduğu için okunur kalsın.
            .foregroundStyle(.labelSecondary)
            .accessibilityHidden(true)
        }
        .animation(DS.Motion.snappy, value: value)
        .sensoryFeedback(.intensityStep, trigger: value)
    }
}

#Preview("Şiddet") {
    @Previewable @State var value = 8
    LightDarkPreview {
        IntensitySlider(value: $value)
            .padding(DS.Layout.cardPadding)
            .background(.bgGroupedSecondary, in: .rect(cornerRadius: DS.Radius.lg))
    }
}
