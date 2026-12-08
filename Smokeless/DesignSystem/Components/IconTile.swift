//
//  IconTile.swift
//  Smokeless
//

import SwiftUI

/// Renkli zeminde SF Symbol: Figma › Lists & Cards › Icon Tile. Zemin `tone.subtle`,
/// ikon `tone.default`. Satır başında `.small`, istatistik kartında `.medium`, boş
/// durumda `.large`.
///
/// Süs: VoiceOver'da gizli, anlamı yanındaki metin taşıyor.
struct IconTile: View {
    enum Size {
        case small, medium, large

        var side: CGFloat {
            switch self {
            case .small: DS.Size.iconTileSmall
            case .medium: DS.Size.iconTileMedium
            case .large: DS.Size.iconTileLarge
            }
        }

        /// Figma'daki eş merkezli köşeler: 6 / 10 / 14.
        var cornerRadius: CGFloat {
            switch self {
            case .small: DS.Radius.xs
            case .medium: DS.Radius.sm
            case .large: DS.Radius.md
            }
        }

        var symbolSize: CGFloat {
            switch self {
            case .small: 16
            case .medium: 20
            case .large: 24
            }
        }
    }

    let systemImage: String
    var tone: DS.Tone = .accent
    var size: Size = .medium

    init(_ systemImage: String, tone: DS.Tone = .accent, size: Size = .medium) {
        self.systemImage = systemImage
        self.tone = tone
        self.size = size
    }

    var body: some View {
        Image(systemName: systemImage)
            .font(.system(size: size.symbolSize))
            .foregroundStyle(tone.default)
            .frame(width: size.side, height: size.side)
            .background(tone.subtle, in: .rect(cornerRadius: size.cornerRadius))
            .accessibilityHidden(true)
    }
}

#Preview("Icon tile") {
    LightDarkPreview {
        VStack(alignment: .leading, spacing: DS.Space.md) {
            HStack(spacing: DS.Space.sm) {
                IconTile("leaf.fill", tone: .accent)
                IconTile("bolt.heart.fill", tone: .craving)
                IconTile("star.fill", tone: .milestone)
                IconTile("wind", tone: .air)
                IconTile("book.closed.fill", tone: .journal)
                IconTile("gearshape.fill", tone: .neutral)
            }
            HStack(alignment: .bottom, spacing: DS.Space.sm) {
                IconTile("bell.fill", size: .small)
                IconTile("bell.fill", size: .medium)
                IconTile("bell.fill", size: .large)
            }
        }
    }
}
