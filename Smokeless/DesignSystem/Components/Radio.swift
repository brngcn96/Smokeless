//
//  Radio.swift
//  Smokeless
//

import SwiftUI

/// Tekli seçim: seçenekler alt alta kartlar, solda daire. Faz 11 Parça 5'te koddan eklendi
/// (Figma'da karşılığı yok, kaynak burası).
///
/// iOS'ta hazır radio buton yok; sistemin karşılığı `Form` içindeki `.inline` `Picker`
/// (onay işaretli satırlar). Bu bileşen, form olmayan ekranlarda (tanıtım, kurulum) az
/// seçenekli tek bir soru için. Ayarlar gibi listelerde sistemin `Picker`'ı.
///
/// Seçilen kartın zemini tonun açığı (`subtle`), kenarı ve dairesi tonun kendisi
/// (`default`), yazısı `onSubtle`: kontrastı `ComponentTests`'teki ton testinde. Fark
/// yalnızca renkte değil: dolu daire ve kenarlık renk görmeyen için de seçimi gösteriyor.
/// VoiceOver "5 yıl, seçili, düğme" okur.
///
/// ```swift
/// RadioGroup(SmokingHistory.allCases, selection: $history) { $0.title }
/// ```
struct RadioGroup<Option: Hashable>: View {
    let options: [Option]
    @Binding var selection: Option
    var tone: DS.Tone = .accent
    let title: (Option) -> LocalizedStringResource
    var detail: (Option) -> LocalizedStringResource?

    init(
        _ options: [Option],
        selection: Binding<Option>,
        tone: DS.Tone = .accent,
        title: @escaping (Option) -> LocalizedStringResource,
        detail: @escaping (Option) -> LocalizedStringResource? = { _ in nil }
    ) {
        self.options = options
        self._selection = selection
        self.tone = tone
        self.title = title
        self.detail = detail
    }

    var body: some View {
        VStack(spacing: DS.Space.xs) {
            ForEach(options, id: \.self) { option in
                RadioButton(
                    title(option),
                    detail: detail(option),
                    tone: tone,
                    isSelected: selection == option
                ) {
                    selection = option
                }
            }
        }
        // Haptic tek yerde, grubun seçimine bağlı: aynı seçeneğe yeniden dokunmak
        // değeri değiştirmediği için titretmiyor.
        .sensoryFeedback(.radioSelection, trigger: selection)
    }
}

/// Grubun tek satırı; tek başına da kullanılabilir (`Chip` gibi durumunu dışarıdan alır).
struct RadioButton: View {
    let title: LocalizedStringResource
    var detail: LocalizedStringResource?
    var tone: DS.Tone = .accent
    let isSelected: Bool
    let action: () -> Void

    init(
        _ title: LocalizedStringResource,
        detail: LocalizedStringResource? = nil,
        tone: DS.Tone = .accent,
        isSelected: Bool,
        action: @escaping () -> Void
    ) {
        self.title = title
        self.detail = detail
        self.tone = tone
        self.isSelected = isSelected
        self.action = action
    }

    var body: some View {
        Button(action: action) {
            HStack(spacing: DS.Space.sm) {
                indicator
                VStack(alignment: .leading, spacing: DS.Space.threeXS) {
                    Text(title)
                        .font(.headline)
                        .foregroundStyle(isSelected ? tone.onSubtle : .labelPrimary)
                    if let detail {
                        Text(detail)
                            .font(.subheadline)
                            .foregroundStyle(.labelSecondary)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .fixedSize(horizontal: false, vertical: true)
            }
            .padding(.horizontal, DS.Layout.cardPadding)
            .padding(.vertical, DS.Space.sm)
            .frame(minHeight: DS.Size.controlLarge)
            .background(isSelected ? tone.subtle : .bgGroupedSecondary, in: .rect(cornerRadius: DS.Radius.lg))
            .overlay {
                // Kenar her zaman çiziliyor (seçili değilken saydam): seçim değişince
                // kart bir piksel bile oynamasın.
                RoundedRectangle(cornerRadius: DS.Radius.lg)
                    .strokeBorder(isSelected ? tone.default : .clear, lineWidth: Self.borderWidth)
            }
        }
        .buttonStyle(.pressable)
        .animation(DS.Motion.snappy, value: isSelected)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }

    /// Daire: boşken gri halka, seçilince tonun halkası ve ortasında büyüyerek gelen nokta.
    /// Reduce Motion'da nokta büyümüyor, yalnızca beliriyor (`MotionEffect`).
    private var indicator: some View {
        ZStack {
            Circle()
                .strokeBorder(isSelected ? tone.default : .labelTertiary, lineWidth: Self.ringWidth)
            Circle()
                .fill(tone.default)
                .padding(Self.dotInset)
                .modifier(MotionEffect(isApplied: !isSelected, scale: 0.3, opacity: 0, reducedOpacity: 0))
        }
        .frame(width: Self.indicatorSide, height: Self.indicatorSide)
        .accessibilityHidden(true)
    }

    private static let borderWidth: CGFloat = 2
    private static let indicatorSide: CGFloat = 24
    private static let ringWidth: CGFloat = 2
    private static let dotInset: CGFloat = 6
}

#Preview("Radio") {
    @Previewable @State var history = SmokingHistory.fiveYears
    @Previewable @State var other = SmokingHistory.tenPlusYears

    LightDarkPreview {
        VStack(spacing: DS.Space.lg) {
            RadioGroup(SmokingHistory.allCases, selection: $history) { $0.title }
            // Açıklamalı ve başka tonda.
            RadioGroup(SmokingHistory.allCases, selection: $other, tone: .air) { $0.title } detail: { option in
                option == .tenPlusYears ? "Pofi en isli hâliyle başlar" : nil
            }
        }
    }
}
