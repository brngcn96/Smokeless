//
//  EmptyState.swift
//  Smokeless
//

import SwiftUI

/// Henüz veri olmayan ekranlar: Figma › Feedback › Empty State. Görsel, kısa başlık,
/// tek cümle ve varsa tek eylem (Tinted). Ton suçlamaz, davet eder.
///
/// İçeride `ContentUnavailableView`: ortalama, boşluklar ve VoiceOver sırası sistemin.
/// Görsel bir spot illüstrasyon, Pofi ya da (küçük, ikincil yerlerde) bir icon tile.
///
/// ```swift
/// EmptyState("Henüz kayıt yok",
///            message: "İstek geldiğinde kaydet; neyin tetiklediğini birlikte görelim.",
///            artwork: .spot(.journal)) {
///     Button("İlk kaydı ekle") { router.isLoggingCraving = true }
/// }
/// ```
struct EmptyState<Actions: View>: View {
    /// Boş durumun görseli.
    enum Artwork {
        case spot(SpotIllustration)
        case pofi(PofiMood)
        case symbol(String, tone: DS.Tone)
    }

    let title: LocalizedStringResource
    let message: LocalizedStringResource
    let artwork: Artwork
    let actions: Actions

    init(
        _ title: LocalizedStringResource,
        message: LocalizedStringResource,
        artwork: Artwork,
        @ViewBuilder actions: () -> Actions
    ) {
        self.title = title
        self.message = message
        self.artwork = artwork
        self.actions = actions()
    }

    var body: some View {
        ContentUnavailableView {
            VStack(spacing: DS.Space.md) {
                artworkView
                Text(title)
                    .font(.title3.weight(.semibold))
                    .foregroundStyle(.labelPrimary)
            }
        } description: {
            Text(message)
                .font(.subheadline)
                .foregroundStyle(.labelSecondary)
        } actions: {
            actions
                .buttonStyle(.tinted)
                .controlSize(.regular)
        }
    }

    @ViewBuilder private var artworkView: some View {
        switch artwork {
        case .spot(let spot):
            Image(spot)
                .resizable()
                .scaledToFit()
                .frame(width: Self.artworkSide, height: Self.artworkSide)
                // Süs: anlamı başlık ve mesaj taşıyor. Gizlenmezse VoiceOver
                // asset adını ("spot journal" gibi) okuyor.
                .accessibilityHidden(true)
        case .pofi(let mood):
            Pofi(mood: mood, size: Self.artworkSide)
        case .symbol(let systemImage, let tone):
            IconTile(systemImage, tone: tone, size: .large)
        }
    }

    /// Spot ve Pofi boş durumda 120 pt.
    private static var artworkSide: CGFloat { 120 }
}

extension EmptyState {
    /// SF Symbol'lü kısa yol: `systemImage` + ton → büyük icon tile.
    init(
        _ title: LocalizedStringResource,
        message: LocalizedStringResource,
        systemImage: String,
        tone: DS.Tone = .accent,
        @ViewBuilder actions: () -> Actions
    ) {
        self.init(title, message: message, artwork: .symbol(systemImage, tone: tone), actions: actions)
    }
}

extension EmptyState where Actions == EmptyView {
    /// Eylemsiz boş durum, ör. ilk günlerde İstatistik.
    init(_ title: LocalizedStringResource, message: LocalizedStringResource, artwork: Artwork) {
        self.init(title, message: message, artwork: artwork) { EmptyView() }
    }

    init(
        _ title: LocalizedStringResource,
        message: LocalizedStringResource,
        systemImage: String,
        tone: DS.Tone = .accent
    ) {
        self.init(title, message: message, artwork: .symbol(systemImage, tone: tone))
    }
}

#Preview("Boş durum") {
    LightDarkPreview {
        EmptyState("Henüz kayıt yok",
                   message: "İstek geldiğinde kaydet; neyin tetiklediğini birlikte görelim.",
                   artwork: .spot(.journal)) {
            Button("İlk kaydı ekle") {}
        }
    }
}

#Preview("Boş durum — Pofi") {
    LightDarkPreview {
        EmptyState("Hava verisi alınamadı",
                   message: "Bağlantı gelince yeniden deneriz.",
                   artwork: .pofi(.support))
    }
}
