//
//  FloatingPofiButton.swift
//  Smokeless
//

import SwiftUI

/// Yüzen Pofi butonu: ekranın üstünde, içeriğin önünde duran yuvarlak buton. Material'daki
/// "floating action button"ın (FAB) yukarıdaki hâli. İçinde isli Pofi, çevresinde iyileşme
/// halkası. Faz 11 Parça 5'te koddan eklendi (Figma'da karşılığı yok).
///
/// Dikkat çekmesi üç düzeyli (`Attention`):
/// - `.none`: beyaz yuvarlak zeminde Pofi, nane rengi halka, yüzen gölge.
/// - `.news`: yeni bir şey var; halka dışa doğru nabız gibi atar, köşede nokta belirir.
/// - `.intro`: buton daha hiç açılmadı (ilk açılış). Nabız ve noktaya ek olarak buton
///   aralıklarla zıplayıp sallanır, yanında "Bana dokun!" balonu durur. Faz 10'un "hareket
///   anlam taşır" kuralının bilinçli istisnası: kullanıcının ilk iş buna dokunması isteniyor.
///
/// Reduce Motion'da hareket yok; nokta ve balon duruyor.
///
/// İçindeki Pofi nefes almıyor; ekranın nefes alan Pofi'si sayaç kartındaki.
///
/// ```swift
/// FloatingPofiButton("Pofi’nin iyileşmesi", soot: 0.6, progress: 0.3, attention: .intro) {
///     isShowingDialog = true
/// }
/// ```
struct FloatingPofiButton: View {
    enum Attention: Equatable, Sendable {
        case none
        case news
        case intro
    }

    /// VoiceOver'ın okuduğu ad; görünen bir yazı yok.
    let label: LocalizedStringResource
    let soot: Double
    var mood: PofiMood = .happy
    /// 0…1: halkanın dolan kısmı.
    let progress: Double
    var attention: Attention = .none
    /// `.intro`'da butonun yanındaki balon.
    var callout: LocalizedStringResource = "Bana dokun!"
    let action: () -> Void

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    init(
        _ label: LocalizedStringResource,
        soot: Double,
        mood: PofiMood = .happy,
        progress: Double,
        attention: Attention = .none,
        callout: LocalizedStringResource = "Bana dokun!",
        action: @escaping () -> Void
    ) {
        self.label = label
        self.soot = soot
        self.mood = mood
        self.progress = progress
        self.attention = attention
        self.callout = callout
        self.action = action
    }

    var body: some View {
        Button(action: action) {
            // Balon butonun parçası: ona dokunmak da pencereyi açıyor. Daire hep sağda
            // sabit; balon gelip gidince yalnızca sola doğru yer kaplıyor.
            HStack(spacing: DS.Space.xs) {
                if attention == .intro {
                    calloutBubble
                        .transition(calloutTransition)
                }
                circle
            }
            .animation(DS.Motion.snappy, value: attention)
        }
        .buttonStyle(.pressable)
        .accessibilityLabel(Text(label))
        .accessibilityValue(accessibilityValue)
    }

    private var circle: some View {
        ZStack {
            if attention != .none && !reduceMotion {
                PulseRing()
            }
            Circle()
                .fill(.bgGroupedSecondary)
                .elevation(.floating)
            progressRing
            Pofi(mood: mood, size: Self.pofiSize, breathes: false, soot: soot)
        }
        .frame(width: DS.Size.floatingButton, height: DS.Size.floatingButton)
        .overlay(alignment: .topTrailing) {
            if attention != .none {
                badge
                    .transition(.opacity)
            }
        }
        .modifier(IntroWiggle(isActive: attention == .intro && !reduceMotion))
    }

    /// Ray açık nane, dolgu canlı nane; saat 12'den başlıyor (`ProgressRing` gibi). Ray gri
    /// değil: koyu modda gri ray siyah zeminde kayboluyor, buton sönük kalıyordu.
    private var progressRing: some View {
        ZStack {
            Circle()
                .stroke(.accentSubtle, lineWidth: Self.ringWidth)
            Circle()
                .trim(from: 0, to: ProgressFraction.clamped(progress))
                .stroke(.accentVivid, style: StrokeStyle(lineWidth: Self.ringWidth, lineCap: .round))
                .rotationEffect(.degrees(-90))
        }
        .padding(Self.ringWidth / 2)
        .accessibilityHidden(true)
    }

    /// Daire üstüne oturan nokta; çevresindeki zemin rengi onu halkadan ayırıyor.
    private var badge: some View {
        Circle()
            .fill(.accentDefault)
            .padding(Self.badgeBorder)
            .background(.bgGroupedSecondary, in: .circle)
            .frame(width: Self.badgeSide, height: Self.badgeSide)
            // Karenin köşesi dairenin dışında kalıyor; nokta daireye doğru kaydırılıyor.
            .offset(x: -Self.badgeInset, y: Self.badgeInset)
            .accessibilityHidden(true)
    }

    /// Sağa, butona bakan konuşma balonu. Butonla aynı ritimde ona doğru dürtüyor.
    private var calloutBubble: some View {
        HStack(spacing: 0) {
            Text(callout)
                .font(.roundedLabel)
                .foregroundStyle(.labelOnAccent)
                .padding(.horizontal, DS.Space.sm)
                .padding(.vertical, DS.Space.xs)
                .background(.accentDefault, in: .capsule)
            Image(systemName: "arrowtriangle.right.fill")
                .font(.system(size: 10))
                .foregroundStyle(.accentDefault)
                .offset(x: -2)
        }
        .fixedSize()
        .elevation(.floating)
        .modifier(CalloutNudge(isActive: !reduceMotion))
        .accessibilityHidden(true)
    }

    private var calloutTransition: AnyTransition {
        reduceMotion ? .opacity : .opacity.combined(with: .scale(scale: 0.6, anchor: .trailing))
    }

    private var accessibilityValue: Text {
        let percent = ProgressFraction.clamped(progress).formatted(ProgressFraction.format)
        return attention == .none ? Text(percent) : Text("\(percent), yeni mesaj")
    }

    private static let pofiSize: CGFloat = 44
    private static let ringWidth: CGFloat = 3.5
    private static let badgeSide: CGFloat = 16
    private static let badgeBorder: CGFloat = 2.5
    private static let badgeInset: CGFloat = 2
}

/// İlk açılışta butonun "buradayım" hareketi: büyüyüp sallanıyor, sonra iki saniye bekliyor.
/// Nabızla aynı araç (`keyframeAnimator`); bu kez iki iz (ölçek, açı) farklı ritimde.
private struct IntroWiggle: ViewModifier {
    let isActive: Bool

    func body(content: Content) -> some View {
        if isActive {
            content
                .keyframeAnimator(initialValue: Wiggle(), repeating: true) { view, wiggle in
                    view
                        .scaleEffect(wiggle.scale)
                        .rotationEffect(.degrees(wiggle.angle))
                } keyframes: { _ in
                    KeyframeTrack(\.scale) {
                        SpringKeyframe(1.15, duration: 0.25, spring: .bouncy)
                        SpringKeyframe(1, duration: 0.45, spring: .bouncy)
                        LinearKeyframe(1, duration: 1.9)
                    }
                    KeyframeTrack(\.angle) {
                        LinearKeyframe(0, duration: 0.15)
                        CubicKeyframe(-12, duration: 0.1)
                        CubicKeyframe(12, duration: 0.12)
                        CubicKeyframe(-8, duration: 0.12)
                        CubicKeyframe(5, duration: 0.1)
                        CubicKeyframe(0, duration: 0.1)
                        LinearKeyframe(0, duration: 1.91)
                    }
                }
        } else {
            content
        }
    }
}

/// Balonun butona doğru iki kez dürtmesi; `IntroWiggle` ile aynı 2,6 sn'lik döngü.
private struct CalloutNudge: ViewModifier {
    let isActive: Bool

    func body(content: Content) -> some View {
        if isActive {
            content
                .keyframeAnimator(initialValue: 0.0, repeating: true) { view, nudge in
                    view.offset(x: nudge)
                } keyframes: { _ in
                    CubicKeyframe(4, duration: 0.2)
                    CubicKeyframe(0, duration: 0.2)
                    CubicKeyframe(4, duration: 0.2)
                    CubicKeyframe(0, duration: 0.2)
                    LinearKeyframe(0, duration: 1.8)
                }
        } else {
            content
        }
    }
}

/// `IntroWiggle`'ın bir karesi. `Pulse` gibi `nonisolated`: çizim closure'ı `@Sendable`.
nonisolated private struct Wiggle {
    var scale: CGFloat = 1
    var angle: Double = 0
}

private struct PulseRing: View {
    var body: some View {
        Circle()
            .stroke(.accentVivid, lineWidth: 3)
            // `PhaseAnimator` sıradaki duruma geçer; burada tek bir değerin zaman içindeki
            // eğrisini anahtar karelerle tarif ediyoruz. `repeating: true` sonsuz döngü.
            .keyframeAnimator(initialValue: Pulse(), repeating: true) { ring, pulse in
                ring
                    .scaleEffect(pulse.scale)
                    .opacity(pulse.opacity)
            } keyframes: { _ in
                KeyframeTrack(\.scale) {
                    LinearKeyframe(1.5, duration: 1.4, timingCurve: .easeOut)
                    LinearKeyframe(1.5, duration: 1)
                }
                KeyframeTrack(\.opacity) {
                    LinearKeyframe(0, duration: 1.4, timingCurve: .easeOut)
                    LinearKeyframe(0, duration: 1)
                }
            }
            .accessibilityHidden(true)
    }
}

/// Nabzın bir karesi. `nonisolated`: `keyframeAnimator`'ın çizim closure'ı `@Sendable`,
/// ana actor'ün dışında çağrılabiliyor; içindeki değerler de oradan okunabilmeli.
nonisolated private struct Pulse {
    var scale: CGFloat = 1
    var opacity: Double = 0.7
}

#Preview("Yüzen Pofi butonu") {
    LightDarkPreview {
        VStack(alignment: .trailing, spacing: DS.Space.xl) {
            FloatingPofiButton("Pofi", soot: 1, progress: 0, attention: .intro) {}
            FloatingPofiButton("Pofi", soot: 0.5, progress: 0.45) {}
            FloatingPofiButton("Pofi", soot: 0, mood: .celebrate, progress: 1, attention: .news) {}
        }
        .padding(DS.Space.md)
    }
}
