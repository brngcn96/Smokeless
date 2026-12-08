//
//  Banner.swift
//  Smokeless
//

import SwiftUI

/// İçerik içinde kalıcı bilgi bandı: Figma › Feedback › Banner. İzin eksik, veri
/// eski, işlem tamamlandı.
///
/// iOS'te "toast" yok: anlık onay için içeriğin kendisi güncellenir (ve
/// `.sensoryFeedback(.success)`), kalıcı bilgi için bu bant. Tek cümle, en fazla bir
/// eylem. Kapatma düğmesi görünürde küçük, dokunma alanı 44 pt.
///
/// Yazılar ve ikonlar `kind.tone.subtle` zeminde ölçüldü: başlık, mesaj ve eylem
/// 4.5:1'in, kapatma ikonu 3:1'in üstünde.
struct Banner: View {
    enum Kind {
        /// Gökyüzü: izin eksik, bilgi.
        case info
        /// Güneş: veri eski, dikkat.
        case warning
        /// Nane: tamamlandı.
        case success

        var tone: DS.Tone {
            switch self {
            case .info: .air
            case .warning: .milestone
            case .success: .accent
            }
        }

        var systemImage: String {
            switch self {
            case .info: "bell.fill"
            case .warning: "exclamationmark.triangle.fill"
            case .success: "checkmark.circle.fill"
            }
        }
    }

    let kind: Kind
    let title: LocalizedStringResource
    let message: LocalizedStringResource
    var actionTitle: LocalizedStringResource?
    var action: (() -> Void)?
    var onClose: (() -> Void)?

    /// Figma'da ikon 22 pt; en geniş sembol (üçgen) bu kutuya sığıyor.
    @ScaledMetric(relativeTo: .title2) private var iconWidth: CGFloat = 28

    init(
        _ kind: Kind,
        title: LocalizedStringResource,
        message: LocalizedStringResource,
        actionTitle: LocalizedStringResource? = nil,
        action: (() -> Void)? = nil,
        onClose: (() -> Void)? = nil
    ) {
        self.kind = kind
        self.title = title
        self.message = message
        self.actionTitle = actionTitle
        self.action = action
        self.onClose = onClose
    }

    var body: some View {
        HStack(alignment: .top, spacing: DS.Space.sm) {
            Image(systemName: kind.systemImage)
                .font(.title2)
                .foregroundStyle(kind.tone.onSubtle)
                // Zil, üçgen ve daire farklı genişlikte; metin sütunu her bantta
                // aynı yerden başlasın.
                .frame(width: iconWidth)
                .accessibilityHidden(true)

            VStack(alignment: .leading, spacing: DS.Space.threeXS) {
                // Başlık ve mesaj VoiceOver'da tek cümle; eylem ayrı bir düğme.
                VStack(alignment: .leading, spacing: DS.Space.threeXS) {
                    Text(title)
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(.labelPrimary)
                    Text(message)
                        .font(.footnote)
                        .foregroundStyle(.labelSecondary)
                }
                .accessibilityElement(children: .combine)

                if let actionTitle, let action {
                    Button(action: action) {
                        Text(actionTitle)
                            .font(.footnote.weight(.semibold))
                            .foregroundStyle(kind.tone.onSubtle)
                            // Dokunma alanı yukarı-aşağı büyüsün, düzen değişmesin.
                            .padding(.vertical, Self.actionHitInset)
                            .contentShape(.rect)
                            .padding(.vertical, -Self.actionHitInset)
                    }
                    .buttonStyle(.plain)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)

            if let onClose {
                Button(action: onClose) {
                    Image(systemName: "xmark")
                        .font(.footnote.weight(.semibold))
                        // Figma'da labelTertiary; tonlu zeminde 3:1'in altında kalıyor
                        // (1.8–2.7). Çalışan bir kontrol olduğu için labelSecondary.
                        .foregroundStyle(.labelSecondary)
                        .frame(width: DS.Size.hitTarget, height: DS.Size.hitTarget)
                        .contentShape(.rect)
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Kapat")
                // Düzende ikon kadar yer kaplasın; dokunma alanı 44 pt kalır.
                .padding(-Self.closeInset)
            }
        }
        .padding(.vertical, Self.verticalPadding)
        .padding(.horizontal, DS.Space.md)
        .background(kind.tone.subtle, in: .rect(cornerRadius: DS.Radius.lg))
    }

    /// Figma'da dikey iç boşluk 14.
    private static let verticalPadding: CGFloat = 14
    /// 44 pt'lik kapatma alanını ikonun görünen boyuna indiren negatif boşluk.
    private static let closeInset: CGFloat = 15
    /// Eylem linkinin görünmeyen dokunma payı (footnote satırı + 2 × 12 ≈ 42 pt).
    private static let actionHitInset: CGFloat = 12
}

#Preview("Banner") {
    LightDarkPreview {
        VStack(spacing: DS.Space.sm) {
            Banner(.info, title: "Bildirimler kapalı",
                   message: "Hatırlatıcılar için bildirimlere izin ver.",
                   actionTitle: "Ayarları aç", action: {}, onClose: {})
            Banner(.warning, title: "Hava kalitesi güncellenemedi",
                   message: "Gösterilen veri 2 saat önceye ait.",
                   actionTitle: "Tekrar dene", action: {})
            Banner(.success, title: "Kayıt eklendi", message: "Direndin! Bu ay 12. kez.")
        }
    }
}
