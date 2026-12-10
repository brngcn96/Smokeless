//
//  IntroPager.swift
//  Smokeless
//

import SwiftUI

/// Tanıtım slaytları: yatay kaydırılan sayfalar.
///
/// `TabView` sekme çubuğundan başka bir şey de olabiliyor: `.page` stiliyle her çocuk
/// bir sayfa, kaydırınca seçim (`selection`) değişiyor. UIKit'teki
/// `UIPageViewController`'ın karşılığı. Sistemin nokta göstergesi kapalı
/// (`indexDisplayMode: .never`); yerine tasarım sisteminin renklerinde kendi
/// göstergemiz (`PageIndicator`) düğmenin üstünde duruyor.
struct IntroPager: View {
    @Binding var page: IntroPage

    var body: some View {
        TabView(selection: $page) {
            ForEach(IntroPage.allCases) { page in
                IntroSlide(page: page)
                    .tag(page)
            }
        }
        .tabViewStyle(.page(indexDisplayMode: .never))
    }
}

/// Tek slayt: görsel, başlık, kısa metin.
struct IntroSlide: View {
    let page: IntroPage

    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    var body: some View {
        // Sığarsa ortalanmış, kaydırmasız; en büyük yazı boyutlarında sığmazsa aynı
        // içerik bir ScrollView'da (görsel orada yerini metne bırakıyor).
        ViewThatFits(in: .vertical) {
            slide(showsArtwork: true)
            ScrollView {
                slide(showsArtwork: !dynamicTypeSize.isAccessibilitySize)
                    .padding(.vertical, DS.Space.xl)
            }
            .scrollBounceBehavior(.basedOnSize)
        }
    }

    private func slide(showsArtwork: Bool) -> some View {
        VStack(spacing: DS.Space.xl) {
            Spacer(minLength: 0)

            if showsArtwork {
                IntroArtwork(page: page)
            }

            VStack(spacing: DS.Space.sm) {
                Text(page.title)
                    .roundedFont(.display)
                    .foregroundStyle(.labelPrimary)
                    .accessibilityAddTraits(.isHeader)
                Text(page.message)
                    .font(.body)
                    .foregroundStyle(.labelSecondary)
            }
            .multilineTextAlignment(.center)
            .fixedSize(horizontal: false, vertical: true)

            Spacer(minLength: 0)
        }
        .padding(.horizontal, DS.Space.twoXL)
        .frame(maxWidth: .infinity)
    }
}

// MARK: - İçerik

extension IntroPage {
    var title: LocalizedStringResource {
        switch self {
        case .counter: "Her dakika sayılır"
        case .journal: "İsteği yakala"
        case .insights: "Örüntünü keşfet"
        case .airQuality: "Temiz havayı izle"
        }
    }

    var message: LocalizedStringResource {
        switch self {
        case .counter:
            "Bıraktığın andan beri geçen süre, içmediğin sigaralar ve biriktirdiğin para canlı sayılır. Vücudundaki iyileşme kilometre taşlarıyla ilerler."
        case .journal:
            "İstek geldiğinde tek dokunuşla kaydet: ne kadar güçlüydü, ne tetikledi, direndin mi? İstersen önce Pofi’yle birlikte nefes al."
        case .insights:
            "Hangi saatlerde ve hangi durumlarda zorlandığını grafiklerde gör, direnme oranının yükselişini izle."
        case .airQuality:
            "Hava kalitesini takip et. Dumansız geçen her gün, temiz havanın değerini biraz daha artırır."
        }
    }
}

/// Slaytın görseli. Süs: anlamı başlık ve metin taşıyor, VoiceOver'da okunmuyor
/// (Pofi ve spot illüstrasyonlar zaten gizli; grafik kesiti burada gizleniyor).
private struct IntroArtwork: View {
    let page: IntroPage

    /// Pofi'nin tanıtım boyutu (`Pofi` belgesindeki 160); illüstrasyonlar biraz büyük,
    /// çünkü çevrelerinde zemin dairesi var.
    private static let pofiSide: CGFloat = 160
    private static let spotSide: CGFloat = 180

    var body: some View {
        switch page {
        case .counter:
            Pofi(mood: .happy, size: Self.pofiSide)
        case .journal:
            spot(.journal)
        case .insights:
            ChartSketch(side: Self.spotSide)
                .accessibilityHidden(true)
        case .airQuality:
            spot(.freshAir)
        }
    }

    private func spot(_ spot: SpotIllustration) -> some View {
        Image(spot)
            .resizable()
            .scaledToFit()
            .frame(width: Self.spotSide, height: Self.spotSide)
    }
}

/// İstatistik slaytındaki küçük grafik kesiti: spot illüstrasyonlar gibi bir zemin
/// dairesi ve içinde yükselen çubuklar. Uygulamadaki haftalık grafiğin sade hâli.
private struct ChartSketch: View {
    let side: CGFloat

    /// Çubukların boyu, en yükseğine göre. Soldan sağa genel bir yükseliş: direnç artıyor.
    private static let heights: [CGFloat] = [0.42, 0.64, 0.5, 0.78, 1]

    var body: some View {
        ZStack {
            // Spot illüstrasyonlardaki zemin dairesi kenara dayanmıyor, çerçevenin
            // ~%80'ini kaplıyor; slaytlar arasında boyut zıplamasın diye aynı oran.
            Circle()
                .fill(.accentSubtle)
                .frame(width: side * 0.8, height: side * 0.8)
            HStack(alignment: .bottom, spacing: side * 0.04) {
                ForEach(Self.heights.indices, id: \.self) { index in
                    RoundedRectangle(cornerRadius: DS.Radius.xs)
                        .fill(index == Self.heights.count - 1 ? Color.accentDefault : Color.chart1)
                        .frame(width: side * 0.08, height: side * 0.34 * Self.heights[index])
                }
            }
            .offset(y: side * 0.03)
        }
        .frame(width: side, height: side)
    }
}

// MARK: - Sayfa göstergesi

/// Kaçıncı slaytta olunduğunu gösteren noktalar; seçili olan uzun bir kapsül.
///
/// VoiceOver için tek öğe: "Sayfa, 2 / 4". Sayfalar arasında VoiceOver kullanıcısı
/// "İleri" düğmesiyle ya da üç parmakla kaydırarak geziyor.
struct PageIndicator: View {
    let count: Int
    let current: Int

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        HStack(spacing: DS.Space.xs) {
            ForEach(0..<count, id: \.self) { index in
                Capsule()
                    .fill(index == current ? Color.accentDefault : Color.labelTertiary)
                    .frame(width: index == current ? 24 : 8, height: 8)
            }
        }
        .animation(reduceMotion ? nil : DS.Motion.snappy, value: current)
        .accessibilityElement()
        .accessibilityLabel("Sayfa")
        .accessibilityValue("\(current + 1) / \(count)")
    }
}

#Preview("Slaytlar") {
    @Previewable @State var page = IntroPage.counter
    LightDarkPreview {
        VStack {
            IntroPager(page: $page)
            PageIndicator(count: IntroPage.allCases.count, current: page.rawValue)
                .padding(.bottom, DS.Space.xl)
        }
        .background(.bgGrouped)
    }
}
