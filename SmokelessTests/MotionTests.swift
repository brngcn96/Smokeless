//
//  MotionTests.swift
//  SmokelessTests
//

import Testing
import SwiftUI
@testable import Smokeless

/// Faz 10 Parça 2'nin saf kuralları: nefes ritmi, skeleton'ın 300 ms kuralı,
/// şiddet rengi ve "İçtim"in sessizliği.
@Suite("Hareket ve geri bildirim")
struct MotionTests {

    // MARK: - Token'lar ve nefes

    @Test("Hareket sınırları Figma'daki motion/* değişkenleriyle aynı")
    func motionLimits() {
        #expect(DS.Motion.tapMax == 0.15)
        #expect(DS.Motion.skeletonDelay == 0.3)
        #expect(DS.Motion.celebrateMax == 1.2)
        #expect(DS.Motion.breathCycle == 5)
    }

    @Test("Nefes fazları sırayla geliyor, toplamı bir döngü (5 sn)")
    func breathCycle() {
        #expect(BreathPhase.allCases == [.rest, .filling, .inhale, .hold, .exhale])
        #expect(BreathPhase.allCases.allSatisfy { $0.duration > 0 })

        let total = BreathPhase.allCases.reduce(0) { $0 + $1.duration }
        #expect(abs(total - DS.Motion.breathCycle) < 1e-9)

        // Nefes verme en uzun faz.
        let longest = BreathPhase.allCases.max { $0.duration < $1.duration }
        #expect(longest == .exhale)
    }

    // MARK: - Skeleton

    @Test(
        "Skeleton ilk 300 ms görünmüyor, içerik gelince kalkıyor",
        arguments: [
            (false, 0.0, SkeletonStage.content),
            (false, 5.0, .content),
            (true, 0.0, .waiting),
            (true, 0.299, .waiting),
            (true, 0.3, .skeleton),
            (true, 10.0, .skeleton),
        ]
    )
    func skeletonStage(isLoading: Bool, elapsed: TimeInterval, expected: SkeletonStage) {
        #expect(SkeletonStage(isLoading: isLoading, elapsed: elapsed) == expected)
    }

    // MARK: - Şiddet rengi

    @Test("Şiddet rengi naneden mandalinaya, oradan kiraza kayıyor")
    func intensityScale() {
        #expect(IntensityScale.mix(for: 1) == .init(from: .calm, to: .rising, fraction: 0))
        #expect(IntensityScale.mix(for: 10) == .init(from: .rising, to: .peak, fraction: 1))

        // Aralık dışı değer uca sabitleniyor.
        #expect(IntensityScale.mix(for: 0) == IntensityScale.mix(for: 1))
        #expect(IntensityScale.mix(for: 42) == IntensityScale.mix(for: 10))

        // Ölçekteki konum her adımda artıyor: hiçbir adım bir öncekiyle aynı ya da
        // ondan "sakin" değil.
        let positions = CravingDraft.intensityRange.map { level in
            let mix = IntensityScale.mix(for: level)
            return (mix.from == .calm ? 0 : 0.5) + mix.fraction * 0.5
        }
        #expect(positions == positions.sorted())
        #expect(Set(positions).count == positions.count)
    }

    /// Slider bir arayüz öğesi ve "7/10" kalın, büyük bir rakam: WCAG'in 3:1 eşiği.
    /// Karışımlar da ölçülüyor, çünkü iki rengin ortası daha açık çıkabilir.
    @Test("Şiddet renkleri her yüzeyde 3:1", arguments: [ColorScheme.light, .dark])
    @MainActor
    func intensityContrast(_ scheme: ColorScheme) {
        let surfaces: [(String, Color)] = [
            ("bgPrimary", .bgPrimary),
            ("bgGrouped", .bgGrouped),
            ("bgGroupedSecondary", .bgGroupedSecondary),
        ]
        for (name, surface) in surfaces {
            for level in CravingDraft.intensityRange {
                let ratio = ColorContrast.ratio(.intensity(level), on: surface, scheme)
                #expect(ratio >= 3, "şiddet \(level), \(name): \(ratio)")
            }
        }
    }

    // MARK: - Haptic

    @Test("\"Direndim\" kutlanıyor, \"İçtim\" sessiz")
    func cravingHaptic() {
        #expect(SensoryFeedback.cravingSaved(resisted: true) == .success)
        #expect(SensoryFeedback.cravingSaved(resisted: false) == nil)
    }
}
