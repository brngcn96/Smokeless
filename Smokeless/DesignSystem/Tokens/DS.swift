//
//  DS.swift
//  Smokeless
//
//  Created by Baran Göcen on 8.12.2026.
//

import SwiftUI

/// Tasarım sisteminin ölçüleri: Figma › Foundations › Spacing & Layout
/// ("Dimensions" koleksiyonu).
///
/// Renkler burada değil, Asset Catalog'da (`Assets.xcassets › DesignSystem`): her
/// token Light ve Dark değeriyle tek bir renk seti. Xcode her set için bir sembol
/// üretiyor, kodda `Color.accentDefault` ya da kısaca `.foregroundStyle(.labelSecondary)`
/// diye yazılıyor. Figma'daki `accent/default` → `accentDefault`.
///
/// Adlar Figma'yla birebir: `space/md` → `DS.Space.md`. Rakamla başlayan adlar
/// Swift'te geçersiz, o yüzden yazıyla: `space/2xl` → `DS.Space.twoXL`.
///
/// `nonisolated`: uygulama hedefinde her şey varsayılan olarak `MainActor`'de. Bu
/// sabitler `Shape.path(in:)` gibi actor dışı yerlerde de okunacak.
nonisolated enum DS {

    /// 4 pt tabanlı, 8 pt ritimli boşluk ölçeği. Yanlarında Figma'nın önerdiği
    /// tipik kullanım.
    nonisolated enum Space {
        static let threeXS: CGFloat = 2
        /// İkon ile metni arası.
        static let twoXS: CGFloat = 4
        /// Satır içi öğeler.
        static let xs: CGFloat = 8
        /// Chip'ler arası, kart içindeki öğeler arası.
        static let sm: CGFloat = 12
        /// Kart içi ve ekran kenarı.
        static let md: CGFloat = 16
        static let lg: CGFloat = 20
        /// Bölümler (kartlar) arası.
        static let xl: CGFloat = 24
        /// Boş durum ve onboarding.
        static let twoXL: CGFloat = 32
        static let threeXL: CGFloat = 40
        static let fourXL: CGFloat = 48
        static let fiveXL: CGFloat = 64
    }

    /// Köşe yarıçapları. Kapsül (`radius/full`) için sabit yok: `Capsule()` ya da
    /// `.capsule` şekli yükseklik ne olursa olsun tam yuvarlak çiziyor.
    nonisolated enum Radius {
        /// Rozet, küçük tile.
        static let xs: CGFloat = 6
        /// Chip içi, segment.
        static let sm: CGFloat = 10
        /// Text field, icon tile.
        static let md: CGFloat = 14
        /// Kart (varsayılan).
        static let lg: CGFloat = 20
        /// Sheet, hero kart.
        static let xl: CGFloat = 28

        /// Eş merkezli köşe: içteki yüzeyin yarıçapı, dıştakinden aradaki boşluk
        /// kadar küçük. Böylece iki kenar arasındaki mesafe köşede de aynı kalıyor.
        /// Çok küçük çıkınca köşe sivri görünmesin diye en az `xs`.
        ///
        /// Kart 20, padding 16 → içteki tile 6.
        static func concentric(outer: CGFloat, padding: CGFloat) -> CGFloat {
            max(outer - padding, xs)
        }
    }

    /// Bileşen boyutları.
    nonisolated enum Size {
        /// En küçük dokunma alanı (HIG). Görsel olarak küçük olan buton da bu
        /// kadar alan kaplar (`.contentShape` + padding).
        static let hitTarget: CGFloat = 44
        /// Buton yükseklikleri: ekran altı ana eylem, kart içi, satır içi.
        static let controlLarge: CGFloat = 52
        static let controlMedium: CGFloat = 44
        static let controlSmall: CGFloat = 32
        /// Icon tile: satır başı, istatistik kartı, boş durum.
        static let iconTileSmall: CGFloat = 28
        static let iconTileMedium: CGFloat = 36
        static let iconTileLarge: CGFloat = 48
        /// İlerleme çubuğunun kalınlığı.
        static let progressBar: CGFloat = 8
        /// İlerleme halkası: kart içi ve hero.
        static let progressRing: CGFloat = 64
        static let progressRingHero: CGFloat = 120
        /// Yüzen yuvarlak buton (`FloatingPofiButton`): Material'daki FAB ölçüsü.
        static let floatingButton: CGFloat = 56
    }

    /// Ekran düzeni.
    nonisolated enum Layout {
        /// Kartlar ve metin ekran kenarından bu kadar içeride başlar. `List` ve
        /// `Form` bunu kendileri uyguluyor; özel `ScrollView`'da
        /// `.padding(.horizontal, DS.Layout.screenMargin)`.
        static let screenMargin: CGFloat = 16
        /// Kartlar ve gruplar arası.
        static let sectionGap: CGFloat = 24
        /// Kartın iç boşluğu.
        static let cardPadding: CGFloat = 16
        /// Grafik eksen ve değer yazılarının büyüyebileceği en üst boyut. Eksen
        /// etiketleri dar sütunlara sıkışık; AX boyutlarında üst üste biniyorlar.
        /// Veri kaybolmuyor: VoiceOver her çubuğu ayrıca okuyor.
        /// `.dynamicTypeSize(...DS.Layout.chartTextMax)`
        static let chartTextMax: DynamicTypeSize = .xxxLarge
    }
}
