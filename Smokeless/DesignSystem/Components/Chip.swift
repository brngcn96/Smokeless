//
//  Chip.swift
//  Smokeless
//

import SwiftUI

/// Seçilebilir kapsül: Figma › Controls › Chip. `.craving` tonu istek kaydındaki
/// tetikleyiciler için, `.accent` genel filtreler için.
///
/// Seçilince yalnızca renk değil kenarlık da değişir; renk görmeyen de farkı görür.
/// İkon bir kez zıplar (`.bounce`) ve hafif bir haptic çalar. VoiceOver "Kahve,
/// seçili, düğme" okur.
///
/// Tekli seçimde (tetikleyici) her chip kendi durumunu bilir:
///
/// ```swift
/// ForEach(CravingTrigger.allCases) { trigger in
///     Chip(trigger.title, systemImage: trigger.systemImage, tone: .craving,
///          isSelected: draft.trigger == trigger) { draft.trigger = trigger }
/// }
/// ```
struct Chip: View {
    let title: LocalizedStringResource
    var systemImage: String?
    var tone: DS.Tone = .accent
    let isSelected: Bool
    let action: () -> Void

    /// Yalnızca seçilince zıplasın diye ayrı bir sayaç; `isSelected`'a bağlansa
    /// bırakınca da zıplardı.
    @State private var bounces = 0
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    init(
        _ title: LocalizedStringResource,
        systemImage: String? = nil,
        tone: DS.Tone = .accent,
        isSelected: Bool,
        action: @escaping () -> Void
    ) {
        self.title = title
        self.systemImage = systemImage
        self.tone = tone
        self.isSelected = isSelected
        self.action = action
    }

    var body: some View {
        Button(action: action) {
            HStack(spacing: Self.iconSpacing) {
                if let systemImage {
                    Image(systemName: systemImage)
                        .foregroundStyle(isSelected ? tone.default : .labelSecondary)
                        .symbolEffect(.bounce, value: bounces)
                        .accessibilityHidden(true)
                }
                Text(title)
                    .foregroundStyle(isSelected ? tone.onSubtle : .labelPrimary)
            }
            .font(.subheadline.weight(.semibold))
            .padding(.horizontal, DS.Space.sm)
            .frame(minHeight: Self.height)
            .background(isSelected ? tone.subtle : .fillSecondary, in: .capsule)
            .overlay {
                Capsule()
                    .strokeBorder(isSelected ? tone.default : .fillSecondary, lineWidth: Self.borderWidth)
            }
        }
        .buttonStyle(.pressable)
        .animation(DS.Motion.snappy, value: isSelected)
        .sensoryFeedback(.chipToggle, trigger: isSelected)
        .onChange(of: isSelected) { _, selected in
            // Reduce Motion'da zıplama yok; seçim rengi ve kenarlık yeterli.
            if selected && !reduceMotion { bounces += 1 }
        }
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }

    /// Figma'daki ölçüler: yükseklik 36, ikon ile yazı arası 6, kenarlık 1.5.
    private static let height: CGFloat = 36
    private static let iconSpacing: CGFloat = 6
    private static let borderWidth: CGFloat = 1.5
}

#Preview("Chip") {
    @Previewable @State var trigger = CravingTrigger.coffee

    LightDarkPreview {
        FlowLayout {
            ForEach(CravingTrigger.allCases, id: \.self) { item in
                Chip(item.title, systemImage: item.systemImage, tone: .craving, isSelected: trigger == item) {
                    trigger = item
                }
            }
        }
    }
}
