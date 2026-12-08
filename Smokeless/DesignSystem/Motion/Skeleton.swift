//
//  Skeleton.swift
//  Smokeless
//
//  Created by Baran Göcen on 8.12.2026.
//

import SwiftUI

/// Yüklenen içeriğin o anki görünümü. Saf kural: geçen süreye göre ne
/// gösterileceğini söyler; süreyi ölçen view.
nonisolated enum SkeletonStage: Equatable, Sendable {
    /// İlk 300 ms: çerçeve yerinde, içi boş. Hızlı gelen içerikte iskelet hiç
    /// görünmez, ekran yanıp sönmez.
    case waiting
    /// Hâlâ bekleniyor: gerçek view iskelete çevrilmiş, nefes ritminde.
    case skeleton
    /// İçerik geldi.
    case content

    /// - Parameter elapsed: Yüklemenin başlamasından bu yana geçen süre (sn).
    init(isLoading: Bool, elapsed: TimeInterval) {
        if !isLoading {
            self = .content
        } else if elapsed < DS.Motion.skeletonDelay {
            self = .waiting
        } else {
            self = .skeleton
        }
    }
}

extension View {
    /// Ağdan gelen içerik yüklenirken view'i iskelete çevirir.
    ///
    /// Gerçek view yer tutucu veriyle çizilir ve `.redacted(reason: .placeholder)`
    /// ile gri bloklara döner. Boyut ve satır sayısı aynı kaldığı için içerik gelince
    /// düzen zıplamaz. Spinner ve shimmer yok.
    ///
    /// - İlk 300 ms hiçbir şey görünmez (`DS.Motion.skeletonDelay`).
    /// - Sonra iskelet belirir ve Pofi'nin ritminde nefes alır; Reduce Motion'da sabit.
    /// - İçerik gelince crossfade (`DS.Motion.smooth`).
    /// - VoiceOver tek bir "Yükleniyor" duyar, parçalar gizli; dokunuşlar kapalı.
    ///
    /// Kartın zeminine değil içeriğine uygulanır; yoksa kart da solar. Hata olursa
    /// `isLoading` hemen `false` olmalı ve hata görünümü gelmeli: sonsuz iskelet yok.
    /// İçerik zaten ekrandayken yenilemede iskelet gösterilmez.
    func skeleton(_ isLoading: Bool) -> some View {
        modifier(SkeletonModifier(isLoading: isLoading))
    }
}

private struct SkeletonModifier: ViewModifier {
    let isLoading: Bool
    /// Yüklemenin başından bu yana geçen süre. İki anda güncelleniyor: yükleme
    /// başlarken (0) ve eşik dolunca; aradaki anlar ekranı değiştirmiyor.
    @State private var elapsed: TimeInterval = 0

    func body(content: Content) -> some View {
        let stage = SkeletonStage(isLoading: isLoading, elapsed: elapsed)
        ZStack {
            if stage == .content {
                content
                    .transition(.opacity)
            } else {
                content
                    .redacted(reason: .placeholder)
                    .modifier(BreathingOpacity())
                    .opacity(stage == .skeleton ? 1 : 0)
                    .allowsHitTesting(false)
                    .accessibilityElement(children: .ignore)
                    .accessibilityLabel(Text("Yükleniyor"))
                    .transition(.opacity)
            }
        }
        .animation(DS.Motion.smooth, value: stage)
        .task(id: isLoading) {
            elapsed = 0
            guard isLoading else { return }
            try? await Task.sleep(for: .seconds(DS.Motion.skeletonDelay))
            guard !Task.isCancelled else { return }
            elapsed = DS.Motion.skeletonDelay
        }
    }
}

/// Skeleton'ın nabzı: nefes alırken koyulaşır, verirken açılır. Döngü
/// `BreathPhase`'in süreleriyle, 5 sn. Reduce Motion açıkken sabit %60.
private struct BreathingOpacity: ViewModifier {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    func body(content: Content) -> some View {
        if reduceMotion {
            content.opacity(0.6)
        } else {
            content.keyframeAnimator(initialValue: BreathPhase.exhale.skeletonOpacity) { view, opacity in
                view.opacity(opacity)
            } keyframes: { _ in
                for phase in BreathPhase.allCases {
                    LinearKeyframe(phase.skeletonOpacity, duration: phase.duration, timingCurve: .easeInOut)
                }
            }
        }
    }
}

private extension BreathPhase {
    /// Faz sonunda iskeletin opaklığı. Ortası (%60) Reduce Motion'daki sabit değer.
    /// Bekleme fazlarında değer değişmiyor, yani iskelet o süre yerinde duruyor.
    var skeletonOpacity: Double {
        switch self {
        case .rest, .exhale: 0.4
        case .filling: 0.6
        case .inhale, .hold: 0.8
        }
    }
}

#Preview("Skeleton") {
    @Previewable @State var isLoading = true

    VStack(spacing: DS.Space.xl) {
        VStack(alignment: .leading, spacing: DS.Space.xs) {
            Text("Günün sözü")
                .font(.headline)
            VStack(alignment: .leading, spacing: DS.Space.xs) {
                Text("Bugün içmediğin her sigara, yarınki sana bir iyilik.")
                    .font(.body)
                Text("Smokeless")
                    .font(.footnote)
                    .foregroundStyle(.labelSecondary)
            }
            .skeleton(isLoading)
        }
        .foregroundStyle(.labelPrimary)
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(DS.Layout.cardPadding)
        .background(.bgGroupedSecondary, in: .rect(cornerRadius: DS.Radius.lg))

        Button(isLoading ? "İçerik geldi" : "Yeniden yükle") { isLoading.toggle() }
            .buttonStyle(.borderedProminent)
    }
    .padding(DS.Layout.screenMargin)
    .frame(maxHeight: .infinity)
    .background(.bgGrouped)
}
