//
//  Progress.swift
//  Smokeless
//

import SwiftUI

/// Doğrusal ilerleme: Figma › Feedback › Progress Bar. 8 pt kapsül, ray
/// `fillSecondary`, dolgu `tone.vivid`. Sıradaki kilometre taşı, günlük hedef.
///
/// İlk görünüşte 0'dan dolar, değer artınca uzar (`DS.Motion.smooth`). Yanında her
/// zaman sözel değer olur ("%42"); renk tek başına anlam taşımaz. VoiceOver yüzdeyi
/// okur; ne olduğunu çağıran `.accessibilityLabel` ile söyler.
struct ProgressBar: View {
    /// 0…1; dışındaki değerler uca sabitlenir.
    let value: Double
    var tone: DS.Tone = .accent

    init(value: Double, tone: DS.Tone = .accent) {
        self.value = value
        self.tone = tone
    }

    var body: some View {
        FillingProgress(value: value) { shown in
            Capsule()
                .fill(.fillSecondary)
                .overlay(alignment: .leading) {
                    GeometryReader { proxy in
                        Capsule()
                            .fill(tone.vivid)
                            // Çok küçük değerde dolgu ezik bir hap gibi durmasın.
                            .frame(width: shown > 0 ? max(proxy.size.width * shown, DS.Size.progressBar) : 0)
                    }
                }
                .frame(height: DS.Size.progressBar)
        }
        .accessibilityElement()
        .accessibilityValue(Text(ProgressFraction.clamped(value), format: ProgressFraction.format))
    }
}

/// Dairesel ilerleme: Figma › Feedback › Progress Ring. Ortada yüzde. Kart içinde
/// `.regular` (64), hero'da `.hero` (120). Çubukla aynı dolma davranışı.
struct ProgressRing: View {
    enum Size {
        case regular, hero

        var side: CGFloat {
            switch self {
            case .regular: DS.Size.progressRing
            case .hero: DS.Size.progressRingHero
            }
        }

        /// Figma'da iç yarıçap dış yarıçapın %78'i, yani halka kalınlığı çapın %11'i:
        /// 64'te 7, 120'de 13.
        var lineWidth: CGFloat { ProgressFraction.ringLineWidth(side: side) }

        var font: Font {
            switch self {
            case .regular: .roundedLabel
            case .hero: .roundedTitle
            }
        }
    }

    let value: Double
    var tone: DS.Tone = .accent
    var size: Size = .regular

    init(value: Double, tone: DS.Tone = .accent, size: Size = .regular) {
        self.value = value
        self.tone = tone
        self.size = size
    }

    var body: some View {
        let percent = Text(ProgressFraction.clamped(value), format: ProgressFraction.format)
        FillingProgress(value: value) { shown in
            ZStack {
                Circle()
                    .strokeBorder(.fillSecondary, lineWidth: size.lineWidth)
                Circle()
                    .inset(by: size.lineWidth / 2)
                    .trim(from: 0, to: shown)
                    .stroke(tone.vivid, style: StrokeStyle(lineWidth: size.lineWidth, lineCap: .round))
                    // Saat 12'den başlasın.
                    .rotationEffect(.degrees(-90))
                percent
                    .font(size.font)
                    .foregroundStyle(.labelPrimary)
                    .monospacedDigit()
                    .lineLimit(1)
                    .minimumScaleFactor(0.5)
                    .padding(size.lineWidth * 1.5)
            }
            .frame(width: size.side, height: size.side)
        }
        .accessibilityElement()
        .accessibilityValue(percent)
    }
}

/// İlerlemenin saf kuralları.
nonisolated enum ProgressFraction {
    static func clamped(_ value: Double) -> Double {
        min(max(value, 0), 1)
    }

    /// Hedefe ilerlemenin yüzdesi: tam sayı, **aşağı** yuvarlanır. %99,6 "%100"
    /// görünmesin; %100 yalnızca gerçekten varılınca yazar.
    static let format = FloatingPointFormatStyle<Double>.Percent.percent
        .precision(.fractionLength(0))
        .rounded(rule: .down)

    /// Halka kalınlığı: Figma'daki iç yarıçap oranı 0.78.
    static func ringLineWidth(side: CGFloat) -> CGFloat {
        side / 2 * (1 - 0.78)
    }
}

/// Değeri ilk görünüşte 0'dan, sonra her değişimde eskisinden `DS.Motion.smooth`
/// ile getirir. Reduce Motion'da değer doğrudan yerine oturur.
private struct FillingProgress<Content: View>: View {
    let value: Double
    @ViewBuilder let content: (Double) -> Content

    @State private var shown: Double = 0
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        content(shown)
            .onAppear(perform: update)
            .onChange(of: value, update)
    }

    private func update() {
        let target = ProgressFraction.clamped(value)
        if reduceMotion {
            shown = target
        } else {
            withAnimation(DS.Motion.smooth) { shown = target }
        }
    }
}

#Preview("İlerleme") {
    @Previewable @State var value = 0.42

    LightDarkPreview {
        VStack(spacing: DS.Space.lg) {
            ProgressBar(value: value, tone: .milestone)
            HStack(spacing: DS.Space.lg) {
                ProgressRing(value: value, tone: .accent)
                ProgressRing(value: value, tone: .air, size: .hero)
            }
            Button("Artır") { value = min(value + 0.1, 1) }
                .buttonStyle(.tinted)
        }
    }
}
