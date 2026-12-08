//
//  StatCard.swift
//  Smokeless
//

import SwiftUI

/// Bir sayı, bir etiket: Figma › Lists & Cards › Stat Card. İkili ızgarada
/// kullanılır: Biriken, İçilmeyen, Direnme %, Ort. şiddet.
///
/// Değer `Double` ve bir `FormatStyle` olarak geliyor: kart rakamı kendisi biçimliyor,
/// değişince rakamlar kayıyor (`.numericRoll`) ve VoiceOver aynı biçimi okuyor —
/// "Biriken, ₺1.240".
///
/// ```swift
/// StatCard("Biriken", value: saved,
///          format: .currency(code: "TRY").precision(.fractionLength(0)),
///          systemImage: "turkishlirasign.circle.fill", tone: .milestone)
/// ```
struct StatCard<Format: FormatStyle>: View
where Format.FormatInput == Double, Format.FormatOutput == String {
    let title: LocalizedStringResource
    let value: Double
    let format: Format
    let systemImage: String
    var tone: DS.Tone = .accent

    init(
        _ title: LocalizedStringResource,
        value: Double,
        format: Format,
        systemImage: String,
        tone: DS.Tone = .accent
    ) {
        self.title = title
        self.value = value
        self.format = format
        self.systemImage = systemImage
        self.tone = tone
    }

    var body: some View {
        VStack(alignment: .leading, spacing: Self.tileSpacing) {
            IconTile(systemImage, tone: tone, size: .medium)
            VStack(alignment: .leading, spacing: DS.Space.threeXS) {
                Text(value, format: format)
                    .font(.roundedStat)
                    .foregroundStyle(.labelPrimary)
                    .numericRoll(value)
                    // "₺12.480" büyük puntoda kutuya sığmayıp ikiye bölünmesin.
                    .lineLimit(1)
                    .minimumScaleFactor(0.6)
                Text(title)
                    .font(.footnote)
                    .foregroundStyle(.labelSecondary)
                    // Etiket kırpılmasın, sarsın.
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(DS.Layout.cardPadding)
        .cardSurface()
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(title))
        .accessibilityValue(Text(value, format: format))
    }

    /// Figma'da ikon ile metin arası 10.
    private static var tileSpacing: CGFloat { 10 }
}

#Preview("Stat kart") {
    @Previewable @State var severity = 5.4
    LightDarkPreview {
        Grid(horizontalSpacing: DS.Space.sm, verticalSpacing: DS.Space.sm) {
            GridRow {
                StatCard("Biriken", value: 1240, format: .currency(code: "TRY").precision(.fractionLength(0)),
                         systemImage: "turkishlirasign.circle.fill", tone: .milestone)
                StatCard("İçilmeyen", value: 84, format: .number,
                         systemImage: "nosign", tone: .craving)
            }
            GridRow {
                StatCard("Direnme", value: 0.72, format: .percent,
                         systemImage: "checkmark.shield.fill", tone: .accent)
                StatCard("Toplam kayıt", value: 86, format: .number,
                         systemImage: "book.closed.fill", tone: .journal)
            }
        }
    }
}
