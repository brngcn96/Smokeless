//
//  Badge.swift
//  Smokeless
//

import SwiftUI

/// Kısa durum etiketi: Figma › Feedback › Badge. "Direndin", "Yeni", "3 gün"; tek
/// kelime ya da kısa sayı, cümle değil. Zemin `tone.subtle`, yazı `tone.onSubtle`.
///
/// Kendi başına düz bir `Text`; bulunduğu satır `.accessibilityElement(children:
/// .combine)` ile okunursa VoiceOver'da satırın etiketine katılır.
struct Badge: View {
    let title: LocalizedStringResource
    var tone: DS.Tone = .accent

    init(_ title: LocalizedStringResource, tone: DS.Tone = .accent) {
        self.title = title
        self.tone = tone
    }

    var body: some View {
        Text(title)
            .font(.roundedCaption)
            .foregroundStyle(tone.onSubtle)
            .padding(.horizontal, DS.Space.xs)
            .frame(minHeight: Self.height)
            .background(tone.subtle, in: .capsule)
    }

    /// Figma'daki rozet yüksekliği; yazı büyüyünce rozet de uzar.
    private static let height: CGFloat = 22
}

#Preview("Rozet") {
    LightDarkPreview {
        HStack(spacing: DS.Space.xs) {
            Badge("Direndin")
            Badge("İçtin", tone: .neutral)
            Badge("Yeni rozet", tone: .milestone)
            Badge("İyi", tone: .air)
            Badge("12 kayıt", tone: .journal)
        }
    }
}
