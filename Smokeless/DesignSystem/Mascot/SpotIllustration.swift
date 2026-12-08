//
//  SpotIllustration.swift
//  Smokeless
//

import SwiftUI

/// Spot illüstrasyonlar: Figma › Illustration › Spot Illustration. Asset catalog'da
/// `Illustrations/` altında SVG, "Preserve Vector Data" açık: her boyutta keskin.
///
/// Boş durumlarda ve tanıtımda Pofi'nin yanında; tek başına anlam taşımaz, yanında
/// hep metin olur.
nonisolated enum SpotIllustration: CaseIterable, Sendable {
    /// Filiz → fidan → çiçek: kilometre taşı ilerlemesi.
    case seedling, sapling, bloom
    /// Birikim.
    case coinJar
    /// Hava kalitesi, nefes.
    case freshAir
    /// Günlük, istatistik.
    case journal

    var assetName: String {
        switch self {
        case .seedling: "spotSeedling"
        case .sapling: "spotSapling"
        case .bloom: "spotBloom"
        case .coinJar: "spotCoinJar"
        case .freshAir: "spotFreshAir"
        case .journal: "spotJournal"
        }
    }
}

extension Image {
    /// `Image(.journal)` — süs olduğu için VoiceOver'da okunmaz.
    init(_ spot: SpotIllustration) {
        self.init(decorative: spot.assetName)
    }
}

#Preview("Spot illüstrasyonlar") {
    LightDarkPreview {
        LazyVGrid(columns: [GridItem(.adaptive(minimum: 96))], spacing: DS.Space.md) {
            ForEach(SpotIllustration.allCases, id: \.self) { spot in
                Image(spot)
                    .resizable()
                    .scaledToFit()
                    .frame(width: 96, height: 96)
            }
        }
    }
}
