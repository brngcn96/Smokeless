//
//  Motion.swift
//  Smokeless
//
//  Created by Baran Göcen on 8.12.2026.
//

import SwiftUI

extension DS {
    /// Hareket token'ları: Figma › Foundations › Motion & Feedback ve Dimensions
    /// koleksiyonundaki yedi `motion/*` değişkeni. Figma'da milisaniye, burada saniye.
    ///
    /// Kurallar: hareket süs değil, anlam taşır (geri bildirim, yönlendirme ya da
    /// kutlama). Ekranda aynı anda tek bir yıldız hareket eder. Dokunuşa 150 ms içinde
    /// karşılık verilir. Reduce Motion açıkken her hareketin sade bir hâli var; kararı
    /// bu klasördeki parçalar veriyor, ekranlar `accessibilityReduceMotion`'ı okumuyor.
    nonisolated enum Motion {
        /// motion/snappy · 250 ms — buton, chip, toggle, kayan sayı.
        static let snappy = Animation.snappy(duration: 0.25)
        /// motion/smooth · 350 ms — kart girişi, crossfade, skeleton → içerik,
        /// dolan ilerleme.
        static let smooth = Animation.smooth(duration: 0.35)
        /// motion/bouncy · 500 ms — yalnızca kutlama: "Direndim" onayı, rozet,
        /// kilometre taşı kartı. Sıradan geçişlerde kullanılmaz.
        static let bouncy = Animation.bouncy(duration: 0.5, extraBounce: 0.1)

        /// motion/tap-max · 150 ms — dokunuşa görünür karşılığın üst sınırı.
        static let tapMax: TimeInterval = 0.15
        /// motion/skeleton-delay · 300 ms — bundan kısa yüklemede skeleton hiç görünmez.
        static let skeletonDelay: TimeInterval = 0.3
        /// motion/celebrate-max · 1200 ms — bir kutlama animasyonunun üst sınırı.
        static let celebrateMax: TimeInterval = 1.2
        /// motion/breath-cycle · 5000 ms — bir nefes. Fazları `BreathPhase`'te.
        static let breathCycle: TimeInterval = 5
    }
}

/// Reduce Motion'a duyarlı tek yardımcı. Kayma ve ölçek yalnızca hareket açıkken
/// uygulanır; Reduce Motion'da aynı değişiklik opaklıkla, yani crossfade olarak
/// anlatılır.
///
/// Geçişler (`.rise`, `.pop`), giriş animasyonu (`.entrance`) ve basma tepkisi
/// (`PressableButtonStyle`) bunun üzerine kurulu.
struct MotionEffect: ViewModifier {
    /// `true`: hareketin "uzak" hâli (henüz görünmemiş ya da basılı).
    var isApplied: Bool
    var offset: CGSize = .zero
    var scale: CGFloat = 1
    /// Uzak hâldeki opaklık, iki modda da.
    var opacity: Double = 1
    /// Reduce Motion açıkken kayma ve ölçeğin yerine geçen opaklık.
    var reducedOpacity: Double = 1

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    func body(content: Content) -> some View {
        let moves = isApplied && !reduceMotion
        let fade = reduceMotion ? min(opacity, reducedOpacity) : opacity
        content
            .scaleEffect(moves ? scale : 1)
            .offset(moves ? offset : .zero)
            .opacity(isApplied ? fade : 1)
    }
}

extension MotionEffect {
    /// Alttan kayarak gelen içerik.
    static func rise(_ isHidden: Bool) -> MotionEffect {
        MotionEffect(
            isApplied: isHidden, offset: CGSize(width: 0, height: DS.Space.md),
            opacity: 0, reducedOpacity: 0
        )
    }

    /// Büyüyerek gelen içerik; kutlama anları için.
    static func pop(_ isHidden: Bool) -> MotionEffect {
        MotionEffect(isApplied: isHidden, scale: 0.85, opacity: 0, reducedOpacity: 0)
    }

    /// Basılı kart ya da büyük buton: %4 küçülür; Reduce Motion'da hafifçe solar.
    static func press(_ isPressed: Bool) -> MotionEffect {
        MotionEffect(isApplied: isPressed, scale: 0.96, reducedOpacity: 0.7)
    }

    /// Ortada açılan pencere (`modalDialog`): %94'ten büyüyerek belirir. `pop`'tan sakin;
    /// kutlama değil, sıradan bir açılış.
    static func dialog(_ isHidden: Bool) -> MotionEffect {
        MotionEffect(isApplied: isHidden, scale: 0.94, opacity: 0, reducedOpacity: 0)
    }
}

/// `if` ile eklenip çıkarılan view'ler için Reduce Motion'a duyarlı geçiş:
/// hareket açıkken kayar ya da büyür, kapalıyken yalnızca belirir.
///
/// ```swift
/// if showsBadge {
///     BadgeView().transition(.pop)
/// }
/// ```
struct MotionTransition: Transition {
    enum Style {
        case rise, pop, dialog
    }

    let style: Style

    func body(content: Content, phase: TransitionPhase) -> some View {
        let isHidden = !phase.isIdentity
        content.modifier(effect(isHidden: isHidden))
    }

    private func effect(isHidden: Bool) -> MotionEffect {
        switch style {
        case .rise: .rise(isHidden)
        case .pop: .pop(isHidden)
        case .dialog: .dialog(isHidden)
        }
    }
}

extension Transition where Self == MotionTransition {
    /// Alttan kayarak gelir, aşağı kayarak gider (`DS.Motion.smooth` ile).
    static var rise: MotionTransition { MotionTransition(style: .rise) }
    /// Büyüyerek gelir; yalnızca kutlamada (`DS.Motion.bouncy` ile).
    static var pop: MotionTransition { MotionTransition(style: .pop) }
    /// Ortadaki pencerenin kartı: hafifçe büyüyerek gelir (`DS.Motion.smooth` ile).
    static var dialog: MotionTransition { MotionTransition(style: .dialog) }
}

/// İlk görünüşte bir kez alttan kayarak belirme. `@State` view yaşadıkça
/// korunduğu için sekme değiştirip dönünce tekrar oynamıyor.
private struct Entrance: ViewModifier {
    let delay: TimeInterval
    @State private var isVisible = false

    func body(content: Content) -> some View {
        content
            .modifier(MotionEffect.rise(!isVisible))
            .onAppear {
                withAnimation(DS.Motion.smooth.delay(delay)) {
                    isVisible = true
                }
            }
    }
}

/// Değişen sayı rakam rakam kayar; Reduce Motion'da doğrudan değişir.
private struct NumericRoll: ViewModifier {
    let value: Double
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    func body(content: Content) -> some View {
        content
            .contentTransition(reduceMotion ? .identity : .numericText(value: value))
            .animation(reduceMotion ? nil : DS.Motion.snappy, value: value)
    }
}

/// Kaydırırken ekranın kenarına yaklaşan kart hafifçe soluyor ve küçülüyor; ortadaki
/// kart tam görünüyor. Reduce Motion'da yalnızca soluyor, ölçek yok.
private struct CardScrollTransition: ViewModifier {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    func body(content: Content) -> some View {
        // Closure MainActor dışında çalışabilir: environment değerini önce yerel
        // bir sabite kopyalıyoruz ki closure yalnızca bir Bool yakalasın.
        let scales = !reduceMotion
        return content.scrollTransition(.interactive, axis: .vertical) { view, phase in
            view
                .opacity(phase.isIdentity ? 1 : 0.7)
                .scaleEffect(phase.isIdentity || !scales ? 1 : 0.96)
        }
    }
}

extension View {
    /// Kaydırma sırasında kenardaki kartı hafifçe geri iter (`scrollTransition`).
    func cardScrollTransition() -> some View {
        modifier(CardScrollTransition())
    }

    /// Yerel veriyle (SwiftData) gelen kartlar için kısa giriş: ilk görünüşte alttan
    /// kayarak belirir. Veri zaten hazır olduğu için skeleton yerine bu.
    /// `delay` ile kartlar sırayla gelir, ör. `Double(index) * 0.05`.
    func entrance(delay: TimeInterval = 0) -> some View {
        modifier(Entrance(delay: delay))
    }

    /// Sayaç ve istatistik rakamları için: değer değişince rakamlar kayar
    /// (`.numericText`); artınca yukarı, azalınca aşağı. Animasyon içeride
    /// (`DS.Motion.snappy`), çağıranın `withAnimation` yazmasına gerek yok.
    func numericRoll(_ value: Double) -> some View {
        modifier(NumericRoll(value: value))
    }
}

#Preview("Geçişler ve kayan sayı") {
    @Previewable @State var days = 3
    @Previewable @State var showsBadge = false

    VStack(spacing: DS.Space.xl) {
        Text("\(days) gün")
            .font(.roundedTitle)
            .numericRoll(Double(days))
        Button("Bir gün ekle") { days += 1 }

        ZStack {
            if showsBadge {
                Label("İlk hafta!", systemImage: "star.fill")
                    .font(.roundedLabel)
                    .foregroundStyle(.accentOnSubtle)
                    .padding(.horizontal, DS.Space.md)
                    .padding(.vertical, DS.Space.xs)
                    .background(.accentSubtle, in: .capsule)
                    .transition(.pop)
            }
        }
        .frame(height: DS.Size.controlMedium)
        Button(showsBadge ? "Gizle" : "Rozeti göster") {
            withAnimation(DS.Motion.bouncy) { showsBadge.toggle() }
        }

        ForEach(0..<3, id: \.self) { index in
            RoundedRectangle(cornerRadius: DS.Radius.lg)
                .fill(.bgGroupedSecondary)
                .frame(height: 56)
                .entrance(delay: Double(index) * 0.05)
        }
    }
    .foregroundStyle(.labelPrimary)
    .padding(DS.Layout.screenMargin)
    .frame(maxHeight: .infinity)
    .background(.bgGrouped)
}
