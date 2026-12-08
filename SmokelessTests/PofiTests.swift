//
//  PofiTests.swift
//  SmokelessTests
//

import Testing
import Foundation
import SwiftUI
import UIKit
@testable import Smokeless

/// Faz 10 Parça 4: Pofi'nin saf kuralları (nefes pozları, duygu), SVG yol okuyucu ve
/// spot illüstrasyon asset'leri.
@Suite("Pofi")
struct PofiTests {

    // MARK: - Nefes

    @Test("Bekle ve Tut fazlarında poz değişmiyor, döngü 5 sn")
    func phasePoses() {
        #expect(PofiPose.pose(for: .rest) == .exhale)
        #expect(PofiPose.pose(for: .filling) == .filling)
        #expect(PofiPose.pose(for: .inhale) == .inhale)
        #expect(PofiPose.pose(for: .hold) == .inhale)
        #expect(PofiPose.pose(for: .exhale) == .exhale)
        let total = BreathPhase.allCases.map(\.duration).reduce(0, +)
        #expect(abs(total - 5) < 0.0001)
    }

    @Test("Şişme Figma'daki oranlarda: genişlik %12, yükseklik %9,6, yanak %30")
    func inhaleScale() {
        #expect(PofiPose.inhale.bodyScale == CGSize(width: 1.12, height: 1.096))
        #expect(PofiPose.inhale.cheekScale == 1.3)
        #expect(PofiPose.exhale.bodyScale == CGSize(width: 1, height: 1))
        // Dolum yarı yolda: her değer iki uç arasında.
        let filling = PofiPose.filling
        #expect(filling.bodyScale.width > 1 && filling.bodyScale.width < 1.12)
        #expect(filling.airHeight > PofiPose.exhale.airHeight && filling.airHeight < PofiPose.inhale.airHeight)
    }

    @Test("Ağız: nefes verilmişken duygunun ağzı, nefes alırken \"o\"")
    func mouths() {
        #expect(PofiPose.exhale.moodMouthOpacity == 1)
        #expect(PofiPose.exhale.breathMouthOpacity == 0)
        for pose in [PofiPose.filling, .inhale] {
            #expect(pose.moodMouthOpacity == 0)
            #expect(pose.breathMouthOpacity == 1)
        }
    }

    // MARK: - Duygu

    private let calendar: Calendar = {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "Europe/Istanbul")!
        return calendar
    }()

    /// 8 Aralık 2026, 15:00 İstanbul.
    private var now: Date {
        calendar.date(from: DateComponents(year: 2026, month: 12, day: 8, hour: 15))!
    }

    private func mood(milestone: Bool = false, minutesAgo: Double?, resisted: Bool = true) -> PofiMood {
        let log = minutesAgo.map { PofiMood.RecentLog(date: now.addingTimeInterval(-$0 * 60), resisted: resisted) }
        return PofiMood.current(hasNewMilestone: milestone, latestLog: log, now: now, calendar: calendar)
    }

    @Test("Kayıt yoksa ya da direndiysen Happy")
    func happy() {
        #expect(mood(minutesAgo: nil) == .happy)
        #expect(mood(minutesAgo: 60) == .happy)
        // Dünkü "İçtim" bugünü etkilemiyor.
        #expect(mood(minutesAgo: 20 * 60, resisted: false) == .happy)
    }

    @Test("Yeni kilometre taşı her şeyin önünde")
    func celebrate() {
        #expect(mood(milestone: true, minutesAgo: nil) == .celebrate)
        #expect(mood(milestone: true, minutesAgo: 1, resisted: false) == .celebrate)
    }

    @Test("Direndikten hemen sonra Calm, 10 dakika sonra Happy")
    func calm() {
        #expect(mood(minutesAgo: 0) == .calm)
        #expect(mood(minutesAgo: 9) == .calm)
        #expect(mood(minutesAgo: 10) == .happy)
    }

    @Test("Bugün \"İçtim\" dediysen Support, gün boyu")
    func support() {
        #expect(mood(minutesAgo: 1, resisted: false) == .support)
        #expect(mood(minutesAgo: 5 * 60, resisted: false) == .support)
    }

    // MARK: - SVG

    @Test("SVG ayrıştırıcı komutları ve eksi ile ayrılmış sayıları okuyor")
    func tokenizer() {
        #expect(SVGPath.tokenize("M1 2C3,4-5.5 6 7 8Z") == [
            .command("M"), .number(1), .number(2),
            .command("C"), .number(3), .number(4), .number(-5.5), .number(6), .number(7), .number(8),
            .command("Z"),
        ])
    }

    @Test("Pofi'nin lobları Figma'daki yerinde")
    @MainActor
    func lobeBounds() {
        let left = PofiGeometry.lobeLeft.boundingRect
        let right = PofiGeometry.lobeRight.boundingRect
        // Sol lob x 27–79, sağ lob 81–133; ikisi de y 136'da (ayak hizası) bitiyor.
        #expect(abs(left.minX - 27) < 1.5 && abs(left.maxX - 79) < 1)
        #expect(abs(right.minX - 81) < 1 && abs(right.maxX - 133) < 1.5)
        #expect(abs(left.maxY - 136) < 1 && abs(right.maxY - 136) < 1)
        // Simetri: iki lobun genişliği aynı.
        #expect(abs(left.width - right.width) < 0.5)
    }

    // MARK: - Spot

    @Test("Spot illüstrasyonların hepsi asset catalog'da", arguments: SpotIllustration.allCases)
    @MainActor
    func spotAssets(_ spot: SpotIllustration) {
        #expect(UIImage(named: spot.assetName) != nil, "\(spot.assetName) yok")
    }
}
