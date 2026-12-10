//
//  FloatingPofiButton.swift
//  Smokeless
//

import SwiftUI

/// Yüzen Pofi butonu: ekranın üstünde, içeriğin önünde duran yuvarlak buton. Material'daki
/// "floating action button"ın (FAB) yukarıdaki hâli. İçinde isli Pofi, çevresinde iyileşme
/// halkası. Faz 11 Parça 5'te koddan eklendi (Figma'da karşılığı yok).
///
/// Göze batması iki katmanlı (Faz 10 hareket kuralı: hareket anlam taşır, ekranda aynı anda
/// tek yıldız hareket eder):
/// - Her zaman: beyaz yuvarlak zeminde koyu Pofi, nane rengi halka, yüzen gölge.
/// - Yeni bir şey varken (`hasNews`): halka dışa doğru nabız gibi atar, köşede nokta belirir.
///   Reduce Motion'da nabız yok, nokta var.
///
/// İçindeki Pofi nefes almıyor; ekranın nefes alan Pofi'si sayaç kartındaki.
///
/// ```swift
/// FloatingPofiButton("Pofi’nin iyileşmesi", soot: 0.6, progress: 0.3, hasNews: true) {
///     isShowingDialog = true
/// }
/// ```
struct FloatingPofiButton: View {
    /// VoiceOver'ın okuduğu ad; görünen bir yazı yok.
    let label: LocalizedStringResource
    let soot: Double
    var mood: PofiMood = .happy
    /// 0…1: halkanın dolan kısmı.
    let progress: Double
    var hasNews: Bool = false
    let action: () -> Void

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    init(
        _ label: LocalizedStringResource,
        soot: Double,
        mood: PofiMood = .happy,
        progress: Double,
        hasNews: Bool = false,
        action: @escaping () -> Void
    ) {
        self.label = label
        self.soot = soot
        self.mood = mood
        self.progress = progress
        self.hasNews = hasNews
        self.action = action
    }

    var body: some View {
        Button(action: action) {
            ZStack {
                if hasNews && !reduceMotion {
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
                if hasNews {
                    badge
                        .transition(.opacity)
                }
            }
            .animation(DS.Motion.snappy, value: hasNews)
        }
        .buttonStyle(.pressable)
        .accessibilityLabel(Text(label))
        .accessibilityValue(accessibilityValue)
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

    private var accessibilityValue: Text {
        let percent = ProgressFraction.clamped(progress).formatted(ProgressFraction.format)
        return hasNews ? Text("\(percent), yeni mesaj") : Text(percent)
    }

    private static let pofiSize: CGFloat = 44
    private static let ringWidth: CGFloat = 3.5
    private static let badgeSide: CGFloat = 16
    private static let badgeBorder: CGFloat = 2.5
    private static let badgeInset: CGFloat = 2
}

/// Dışa doğru büyüyüp sönen halka: 1,4 sn'de büyür, 1 sn bekler, baştan.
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
        HStack(spacing: DS.Space.xl) {
            FloatingPofiButton("Pofi", soot: 1, progress: 0, hasNews: true) {}
            FloatingPofiButton("Pofi", soot: 0.5, progress: 0.45) {}
            FloatingPofiButton("Pofi", soot: 0, mood: .celebrate, progress: 1, hasNews: true) {}
        }
        .padding(DS.Space.md)
    }
}
