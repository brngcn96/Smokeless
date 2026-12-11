//
//  Pofi.swift
//  Smokeless
//

import SwiftUI

/// Smokeless'ın maskotu Pofi: sevimli, hafif gerçekçi bir akciğer. Figma › Mascot / Pofi.
///
/// Durmadan, uygulamanın ortak ritminde (`BreathPhase`, 5 sn) nefes alır:
/// bekle → hava soluk borusundan iner, loblar üstten dolar, ağız "o" olur → iki lob
/// balon gibi şişer, yanaklar pembeleşir → tutar → yavaşça verir, ağız duygudaki
/// hâline döner.
///
/// ```swift
/// Pofi(mood: .celebrate, size: 120)
/// ```
///
/// Süs: VoiceOver'da gizli, anlamı yanındaki metin taşır. Reduce Motion açıkken ya da
/// `breathes: false` ile durağan (nefes verilmiş hâl). Boyut 64 (satır), 120 (kart,
/// boş durum), 160 (tanıtım); çizim her boyutta vektör.
///
/// İsli Pofi (Faz 11 Parça 5): `soot` 0'dan büyükse renkler kömür grisine karışır ve
/// loblarda is lekeleri belirir. Sigara geçmişine göre isli başlayıp her kilometre taşında açılan
/// hâl (`LungRecovery`); yüzen butonda ve penceresinde.
///
/// ```swift
/// Pofi(size: 140, soot: 0.6)
/// ```
struct Pofi: View {
    var mood: PofiMood = .happy
    var size: CGFloat = 120
    var breathes: Bool = true
    /// Verilirse Pofi kendi ritmiyle değil bu fazla nefes alır: "Benimle nefes al"
    /// adımında ekrandaki "Nefes al / Tut / Ver" yazısıyla aynı anda kalsın diye.
    var phase: BreathPhase? = nil
    /// İs: 0 bugünkü pembe Pofi, 1 en isli (10+ yıl içmiş birinin bıraktığı an).
    /// Değişince renk `DS.Motion.smooth` ile geçer.
    var soot: Double = 0

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        let palette = PofiPalette(soot: soot)
        Group {
            if let phase, breathes && !reduceMotion {
                // Fazı dışarıdan gelen değer belirliyor; geçişi o fazın eğrisi.
                PofiFigure(mood: mood, pose: .pose(for: phase), size: size, palette: palette)
                    .animation(phase.animation, value: phase)
            } else if breathes && !reduceMotion {
                // Fazları sırayla, sonsuza kadar gezer; her faza o fazın animasyonuyla
                // geçer ve animasyon bitince sıradakine geçer.
                PhaseAnimator(BreathPhase.allCases) { phase in
                    PofiFigure(mood: mood, pose: .pose(for: phase), size: size, palette: palette)
                } animation: { phase in
                    phase.animation
                }
            } else {
                PofiFigure(mood: mood, pose: .exhale, size: size, palette: palette)
            }
        }
        .frame(width: size, height: size)
        .animation(DS.Motion.smooth, value: mood)
        .animation(DS.Motion.smooth, value: palette)
        .accessibilityHidden(true)
    }
}

extension BreathPhase {
    /// Bu faza geçerken kullanılan eğri. Bekle ve Tut'ta poz değişmez; düz bir eğri
    /// yalnızca süre kadar bekletir.
    var animation: Animation {
        switch self {
        case .rest, .hold: .linear(duration: duration)
        case .filling, .inhale, .exhale: .easeInOut(duration: duration)
        }
    }
}

// MARK: - Çizim

/// Bir pozun tek karesi. Bütün sayılar Figma'daki 160 × 160'lık çizim alanında;
/// `k` onları istenen boyuta taşır.
private struct PofiFigure: View {
    let mood: PofiMood
    let pose: PofiPose
    let size: CGFloat

    /// Renkler; isli Pofi'de kömür grisine karışmış hâlleri.
    let palette: PofiPalette

    private typealias G = PofiGeometry

    private var k: CGFloat { size / 160 }

    var body: some View {
        ZStack {
            PofiPath(G.shadow)
                .fill(.fillSecondary)
                .scaleEffect(x: pose.shadowScale, y: 1, anchor: G.anchor(80, 150))

            arms
                .modifier(BodyScale(pose: pose))

            PofiPath(G.feet).fill(palette.pinkDark)

            trachea
                .offset(y: pose.tracheaOffset * k)

            lungs
                .modifier(BodyScale(pose: pose))

            if mood == .celebrate {
                PofiPath(G.stars).fill(palette.sun)
                    .transition(.opacity)
            }

            ForEach(pose.bubbles.indices, id: \.self) { index in
                let bubble = pose.bubbles[index]
                PofiEllipse(cx: bubble.x, cy: bubble.y, rx: bubble.radius, ry: bubble.radius)
                    // İsli Pofi gri kabarcıklar veriyor; iyileştikçe beyazlaşıyor.
                    .fill(palette.bubble)
                    .opacity(bubble.opacity)
            }
        }
        .frame(width: size, height: size)
    }

    // MARK: Parçalar

    @ViewBuilder private var arms: some View {
        switch mood {
        case .celebrate: PofiPath(G.armsRaised).fill(palette.pinkDark)
        case .happy, .calm: PofiPath(G.armsDown).fill(palette.pinkDark)
        case .support: EmptyView() // elleri kalbinde, yüzün üstünde çiziliyor
        }
    }

    private var trachea: some View {
        ZStack {
            PofiPath(G.trachea).fill(palette.pinkDark)
            PofiPath(G.tracheaRings).stroke(palette.pink, style: line(2.4))
        }
    }

    private var lungs: some View {
        ZStack {
            // Astar: iki lob arasındaki dalgalı aralık boş kalınca arkadaki zemin
            // görünüyordu — açık zeminde fark edilmiyor, koyu zeminde (Dark, Tinted ikon)
            // siyah bir çatlak gibi duruyordu. Lobların içe doğru biraz genişletilmiş
            // kopyası koyu pembeyle çiziliyor; aralık artık bronşlarla aynı renkte bir kıvrım.
            ZStack {
                PofiPath(G.lobeLeft).fill(palette.pinkDark)
                    .scaleEffect(x: 1.08, y: 1, anchor: UnitPoint(x: 0.1, y: 0.5))
                PofiPath(G.lobeRight).fill(palette.pinkDark)
                    .scaleEffect(x: 1.08, y: 1, anchor: UnitPoint(x: 0.9, y: 0.5))
            }
            .accessibilityHidden(true)

            lobe(G.lobeLeft, airX: 20, dx: 1.2)
            lobe(G.lobeRight, airX: 78, dx: -1.2)

            // İs lekeleri: isle birlikte koyulaşıp iyileştikçe siliniyor. Pembe Pofi'de hiç
            // çizilmiyor.
            if palette.soot > 0 {
                PofiPath(G.sootSpecks)
                    .fill(palette.speck)
                    .opacity(palette.soot * 0.75)
            }

            PofiPath(G.fissures).stroke(palette.pinkDark, style: line(2)).opacity(0.4)
            PofiPath(G.bronchi).stroke(palette.pinkDark, style: line(3.6))
            PofiPath(G.bronchioles).stroke(palette.pinkDark, style: line(2.2)).opacity(0.6)

            Group {
                PofiPath(G.shineLeft).stroke(palette.pinkLight, style: line(5))
                PofiPath(G.shineRight).fill(palette.pinkLight)
            }
            .opacity(pose.shineOpacity)

            ForEach([54, 106] as [CGFloat], id: \.self) { cx in
                PofiPath(G.ellipse(cx, 100, 8, 5))
                    .fill(palette.blush)
                    .opacity(pose.cheekOpacity)
                    .scaleEffect(pose.cheekScale, anchor: G.anchor(cx, 100))
            }

            face

            // Nefes ağzı: "o" ve içinde dil.
            Group {
                PofiEllipse(cx: 80, cy: pose.breathMouthY,
                            rx: pose.breathMouth.width, ry: pose.breathMouth.height)
                    .fill(palette.ink)
                PofiEllipse(cx: 80, cy: pose.breathTongueY,
                            rx: pose.breathTongue.width, ry: pose.breathTongue.height)
                    .fill(palette.blush)
            }
            .opacity(pose.breathMouthOpacity)

            if mood == .support {
                PofiPath(G.heart).fill(palette.heart)
                PofiPath(G.handsOnHeart).fill(palette.pinkDark)
            }
        }
    }

    /// Lob: pembe dolgu, üstünde yukarıdan inen hava; ikisi de lobun biçimiyle kırpılır.
    private func lobe(_ shape: Path, airX: CGFloat, dx: CGFloat) -> some View {
        ZStack {
            PofiPath(shape).fill(palette.pink)
            // Hava, gövdeyle birlikte ölçeklendiği için yüksekliği ölçeğe bölünüyor:
            // ekranda Figma'daki 54 / 116 pt kalsın.
            //
            // Kendi `Shape`'imiz değil, `frame` ile boyutlanan bir dikdörtgen: (1) özel
            // `animatableData`'lı şekil, `mask`'ın içinde faz geçişlerinde bir iki kare
            // hedef yüksekliğe zıplıyordu (lob bir an bembeyaz "parlıyordu"); `frame`
            // yüksekliğini SwiftUI kendisi kare kare çiziyor. (2) Gradyan artık 160'lık
            // alana değil havanın kendisine yayılıyor; alt kenarı Figma'daki gibi yumuşak.
            Rectangle()
                .fill(LinearGradient(stops: [
                    .init(color: palette.pinkLight.opacity(0.6), location: 0),
                    .init(color: palette.pinkLight.opacity(0.5), location: 0.72),
                    .init(color: palette.pinkLight.opacity(0), location: 1),
                ], startPoint: .top, endPoint: .bottom))
                .frame(width: 64 * k, height: pose.airHeight / pose.bodyScale.height * k)
                .opacity(pose.airOpacity)
                .offset(x: airX * k, y: 43 * k)
                .frame(width: size, height: size, alignment: .topLeading)
        }
        .mask { PofiPath(shape) }
        .offset(x: dx * k)
    }

    @ViewBuilder private var face: some View {
        switch mood {
        case .happy:
            openEyes
            PofiPath(G.happyMouth).stroke(palette.ink, style: line(3)).opacity(pose.moodMouthOpacity)
        case .celebrate:
            PofiPath(G.celebrateEyes).stroke(palette.ink, style: line(3))
            Group {
                PofiPath(G.celebrateMouth).fill(palette.ink)
                PofiPath(G.celebrateTongue).fill(palette.blush)
            }
            .opacity(pose.moodMouthOpacity)
        case .calm:
            PofiPath(G.calmEyes).stroke(palette.ink, style: line(3))
            PofiPath(G.calmMouth).stroke(palette.ink, style: line(2.5)).opacity(pose.moodMouthOpacity)
        case .support:
            openEyes
            PofiPath(G.supportBrows).stroke(palette.ink, style: line(2.5))
            PofiPath(G.supportMouth).stroke(palette.ink, style: line(2.8)).opacity(pose.moodMouthOpacity)
        }
    }

    private var openEyes: some View {
        ZStack {
            PofiPath(G.eyes).fill(palette.ink)
            PofiPath(G.eyeSparkles).fill(.white)
        }
    }

    /// Figma'daki çizgiler: yuvarlak uç, yuvarlak köşe; kalınlık boyutla ölçeklenir.
    private func line(_ width: CGFloat) -> StrokeStyle {
        StrokeStyle(lineWidth: width * k, lineCap: .round, lineJoin: .round)
    }
}

/// Gövde ayakların hizasından (160'lık alanda y = 136) büyür.
private struct BodyScale: ViewModifier {
    let pose: PofiPose

    func body(content: Content) -> some View {
        content.scaleEffect(
            x: pose.bodyScale.width, y: pose.bodyScale.height,
            anchor: PofiGeometry.anchor(80, 136)
        )
    }
}

// MARK: - Şekiller

/// 160 × 160'lık alanda çizilmiş sabit bir yol; çerçeveye ölçeklenir.
nonisolated private struct PofiPath: Shape {
    let path: Path

    init(_ path: Path) { self.path = path }

    func path(in rect: CGRect) -> Path {
        let k = min(rect.width, rect.height) / 160
        return path.applying(CGAffineTransform(scaleX: k, y: k))
    }
}

/// Ölçüleri animasyonla değişen elips (nefes ağzı, hava kabarcıkları). `animatableData`
/// sayesinde SwiftUI eski ve yeni değer arasındaki her kareyi çizer.
nonisolated private struct PofiEllipse: Shape {
    var cx: CGFloat
    var cy: CGFloat
    var rx: CGFloat
    var ry: CGFloat

    var animatableData: AnimatablePair<AnimatablePair<CGFloat, CGFloat>, AnimatablePair<CGFloat, CGFloat>> {
        get { AnimatablePair(AnimatablePair(cx, cy), AnimatablePair(rx, ry)) }
        set {
            cx = newValue.first.first
            cy = newValue.first.second
            rx = newValue.second.first
            ry = newValue.second.second
        }
    }

    func path(in rect: CGRect) -> Path {
        let k = min(rect.width, rect.height) / 160
        return Path(ellipseIn: CGRect(x: (cx - rx) * k, y: (cy - ry) * k, width: rx * 2 * k, height: ry * 2 * k))
    }
}

// MARK: - Geometri

/// Figma › Mascot / Pofi betiğindeki şekiller, birebir (160 × 160).
enum PofiGeometry {
    /// Maskotun kendi renkleri: illüstrasyon, iki modda aynı. Gölge hariç; o
    /// `fillSecondary` ile zemine uyuyor.
    nonisolated enum Palette {
        static let pink = Color(hex: 0xFFB3B3)
        static let pinkDark = Color(hex: 0xFF8585)
        static let pinkLight = Color(hex: 0xFFF0F0)
        static let blush = Color(hex: 0xFF5C5C)
        static let heart = Color(hex: 0xF03A3A)
        static let ink = Color(hex: 0x0E0E0D)
        static let sun = Color(hex: 0xFFC526)
    }

    /// İsli Pofi'nin renkleri (`soot` = 1): pembelerin kömür grisi karşılıkları. Tam siyah
    /// değil: en açık gövde rengi (`pink`) bile göz ve ağızla 3:1 kontrast veriyor ki yüz
    /// okunsun (testli). Siyahlığı koyu kenarlar, bronşlar ve is lekeleri taşıyor.
    /// Kenarlar (`pinkDark`) da tam koyu değil: koyu modda kol ve ayaklar zeminde kayboluyordu.
    nonisolated enum Soot {
        static let pink = Color(hex: 0x67615F)
        static let pinkDark = Color(hex: 0x4A4442)
        static let pinkLight = Color(hex: 0x8E8886)
        static let blush = Color(hex: 0x7A5654)
        static let heart = Color(hex: 0x8C3B3B)
        /// Nefes kabarcıkları; pembe Pofi'de beyaz.
        static let bubble = Color(hex: 0xA19B99)
        /// Loblardaki is lekeleri; yalnızca isli Pofi'de.
        static let speck = Color(hex: 0x2A2625)
    }

    static func anchor(_ x: CGFloat, _ y: CGFloat) -> UnitPoint {
        UnitPoint(x: x / 160, y: y / 160)
    }

    static func ellipse(_ cx: CGFloat, _ cy: CGFloat, _ rx: CGFloat, _ ry: CGFloat, rotation degrees: CGFloat = 0) -> Path {
        let transform = CGAffineTransform(translationX: cx, y: cy).rotated(by: degrees * .pi / 180)
        return Path(ellipseIn: CGRect(x: -rx, y: -ry, width: rx * 2, height: ry * 2)).applying(transform)
    }

    static func union(_ paths: Path...) -> Path {
        var result = Path()
        for path in paths { result.addPath(path) }
        return result
    }

    /// Figma'daki dört köşeli yıldız (kübik eğrilerle, uçları sivri).
    static func star(_ cx: CGFloat, _ cy: CGFloat, _ r: CGFloat) -> Path {
        let c = r * 0.18
        return SVGPath.parse("""
        M\(cx) \(cy - r) C\(cx + c) \(cy - c) \(cx + c) \(cy - c) \(cx + r) \(cy) \
        C\(cx + c) \(cy + c) \(cx + c) \(cy + c) \(cx) \(cy + r) \
        C\(cx - c) \(cy + c) \(cx - c) \(cy + c) \(cx - r) \(cy) \
        C\(cx - c) \(cy - c) \(cx - c) \(cy - c) \(cx) \(cy - r)Z
        """)
    }

    static let shadow = ellipse(80, 150, 44, 6)
    static let feet = union(ellipse(64, 140, 13, 6.5), ellipse(96, 140, 13, 6.5))
    static let armsDown = union(ellipse(26, 106, 9, 5.5, rotation: -30), ellipse(134, 106, 9, 5.5, rotation: 30))
    static let armsRaised = union(ellipse(31, 66, 10, 6, rotation: -50), ellipse(129, 66, 10, 6, rotation: 50))
    static let handsOnHeart = union(ellipse(68, 121, 5.5, 4.5), ellipse(92, 121, 5.5, 4.5))

    static let trachea = union(
        Path(roundedRect: CGRect(x: 71, y: 11, width: 18, height: 8), cornerRadius: 4),
        Path(roundedRect: CGRect(x: 73, y: 14, width: 14, height: 46), cornerRadius: 7)
    )
    static let tracheaRings = SVGPath.parse("M76.5 24 L83.5 24 M76.5 31 L83.5 31 M76.5 38 L83.5 38 M76.5 45 L83.5 45")

    static let lobeLeft = SVGPath.parse(
        "M77 52 C77 46 72 42 65 45 C46 52 30 76 28 106 C27 118 27 128 29 136 C40 129 55 128 67 133 C73 135.5 78 134 78.5 128 L79 62 C79 58 78 55 77 52Z"
    )
    /// Sağ lobdaki girinti kalp çentiği (gerçek akciğerdeki gibi).
    static let lobeRight = SVGPath.parse(
        "M83 52 C83 46 88 42 95 45 C114 52 130 76 132 106 C133 118 133 128 131 136 C120 129 106 128 97 133 C91 136 86.5 134.5 86 129 C85.5 124 89 118.5 88.5 113 C88 107 82 104.5 81 99 L81 62 C81 58 82 55 83 52Z"
    )
    static let fissures = SVGPath.parse("M31 97 C36 110 40 120 43 128 M129 97 C124 110 120 120 117 128")
    static let bronchi = SVGPath.parse(
        "M80 52 L80 58 M80 57 C75 61 70 63.5 63 68.5 M80 57 C85 61 90 63.5 97 68.5 M70.5 63.8 C69 66 68 69 67.6 72.5 M89.5 63.8 C91 66 92 69 92.4 72.5"
    )
    static let bronchioles = SVGPath.parse(
        "M63 68.5 C58 71 54 72.5 49 73 M97 68.5 C102 71 106 72.5 111 73 M56 71.2 C54 74 53 77 52.6 80 M104 71.2 C106 74 107 77 107.4 80"
    )
    static let shineLeft = SVGPath.parse("M42 78 C45 67 52 59 60 55")
    static let shineRight = ellipse(113, 70, 3.2, 3.2)

    static let eyes = union(ellipse(66, 86, 5.5, 7), ellipse(94, 86, 5.5, 7))
    static let eyeSparkles = union(ellipse(68, 83, 1.9, 1.9), ellipse(96, 83, 1.9, 1.9))
    static let happyMouth = SVGPath.parse("M74 96 C77 100.5 83 100.5 86 96")
    static let celebrateEyes = SVGPath.parse("M60 88 C62 82 70 82 72 88 M88 88 C90 82 98 82 100 88")
    static let celebrateMouth = SVGPath.parse("M72 95 L88 95 C88 102 84.5 106 80 106 C75.5 106 72 102 72 95Z")
    static let celebrateTongue = SVGPath.parse("M75 102 C77 99 83 99 85 102 C84 104.8 82.2 106 80 106 C77.8 106 76 104.8 75 102Z")
    static let calmEyes = SVGPath.parse("M60 86 C62 91 70 91 72 86 M88 86 C90 91 98 91 100 86")
    static let calmMouth = SVGPath.parse("M76 97 C78 99.5 82 99.5 84 97")
    static let supportBrows = SVGPath.parse("M60 76 C63 73.5 67 73.5 70 75 M90 75 C93 73.5 97 73.5 100 76")
    static let supportMouth = SVGPath.parse("M75 96 C78 99 82 99 85 96")
    static let heart = SVGPath.parse(
        "M80 131 C72 125 67.5 121 67.5 116 C67.5 112.5 70 110 73.3 110 C76.2 110 78.4 111.8 80 114.2 C81.6 111.8 83.8 110 86.7 110 C90 110 92.5 112.5 92.5 116 C92.5 121 88 125 80 131Z"
    )
    static let stars = union(star(22, 40, 7), star(140, 34, 6), star(146, 84, 4))
    /// İs lekeleri: alt loblarda, yüzden, yanaklardan ve kalpteki ellerden uzakta. Bilerek
    /// simetrik değil; gerçek is lekesi gibi dağınık dursun.
    static let sootSpecks = union(
        ellipse(43, 106, 3.4, 2.7, rotation: 25),
        ellipse(50, 124, 2.8, 2.2, rotation: -10),
        ellipse(37, 90, 2, 1.8),
        ellipse(118, 108, 3, 2.5, rotation: -30),
        ellipse(109, 125, 2.4, 2, rotation: 15),
        ellipse(124, 92, 2.2, 1.8)
    )
}

/// Pofi'nin o anki renkleri. `soot` 0'da `PofiGeometry.Palette`'in kendisi; 1'e doğru her
/// renk kendi is karşılığına (`PofiGeometry.Soot`) karışıyor. Karışım `Color.mix` ile,
/// algısal (perceptual) renk uzayında: ara tonlar gözde eşit adımlarla koyulaşıyor.
/// Göz ve ağız (`ink`) ile kutlama yıldızları (`sun`) hiç değişmiyor.
nonisolated struct PofiPalette: Equatable, Sendable {
    /// 0…1; dışındaki değerler uca sabitlenir.
    let soot: Double

    init(soot: Double) {
        self.soot = min(max(soot, 0), 1)
    }

    private typealias P = PofiGeometry.Palette
    private typealias S = PofiGeometry.Soot

    var pink: Color { mixed(P.pink, S.pink) }
    var pinkDark: Color { mixed(P.pinkDark, S.pinkDark) }
    var pinkLight: Color { mixed(P.pinkLight, S.pinkLight) }
    var blush: Color { mixed(P.blush, S.blush) }
    var heart: Color { mixed(P.heart, S.heart) }
    var bubble: Color { mixed(.white, S.bubble) }
    var speck: Color { S.speck }
    var ink: Color { P.ink }
    var sun: Color { P.sun }

    /// Pembe Pofi karışımdan hiç geçmiyor: her yerde kullanılan sağlıklı renkler birebir aynı
    /// kalsın, nefes sırasında boşuna hesap yapılmasın.
    private func mixed(_ healthy: Color, _ sooty: Color) -> Color {
        soot == 0 ? healthy : healthy.mix(with: sooty, by: soot)
    }
}

extension Color {
    /// `0xFFB3B3` → sRGB renk. Yalnızca illüstrasyonlarda; arayüz renkleri asset'ten.
    nonisolated init(hex: UInt32) {
        self.init(
            .sRGB,
            red: Double((hex >> 16) & 0xFF) / 255,
            green: Double((hex >> 8) & 0xFF) / 255,
            blue: Double(hex & 0xFF) / 255
        )
    }
}

#Preview("Pofi — duygular") {
    LightDarkPreview {
        HStack(spacing: DS.Space.md) {
            ForEach(PofiMood.allCases, id: \.self) { mood in
                Pofi(mood: mood, size: 80)
            }
        }
    }
}

#Preview("Pofi — durağan, 160") {
    Pofi(mood: .happy, size: 160, breathes: false)
        .padding()
}

#Preview("Pofi — isli (1 yıl, 5 yıl, 10+ yıl, iyileşmiş)") {
    @Previewable @State var soot = 1.0

    LightDarkPreview {
        VStack(spacing: DS.Space.md) {
            HStack(spacing: DS.Space.sm) {
                ForEach([1, 0.75, 0.45, 0], id: \.self) { level in
                    Pofi(size: 72, breathes: false, soot: level)
                }
            }
            Pofi(size: 140, soot: soot)
            Slider(value: $soot, in: 0...1)
        }
    }
}
