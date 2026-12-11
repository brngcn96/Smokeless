//
//  CelebrationTests.swift
//  SmokelessTests
//

import Testing
import Foundation
import SwiftUI
@testable import Smokeless

/// Faz 10 Parça 8: hangi kilometre taşının kutlanacağı, kaydın saklanması, konfetinin
/// süre bütçesi, kart yazılarının kontrastı ve bildirimin açtığı yer.
@Suite("Kutlama")
struct CelebrationTests {

    private let quitDate = Date(timeIntervalSinceReferenceDate: 786_574_800)
    private let threeDays: TimeInterval = 3 * 86_400 + 600

    // MARK: - Kural

    @Test("İlk taştan önce kutlanacak bir şey yok")
    func nothingBeforeFirst() {
        #expect(MilestoneCelebration.pending(elapsed: 19 * 60, quitDate: quitDate, record: nil) == nil)
    }

    @Test("Kayıt yoksa en son geçilen taş kutlanıyor (aradakiler değil)")
    func latestOnly() {
        let pending = MilestoneCelebration.pending(elapsed: threeDays, quitDate: quitDate, record: nil)
        #expect(pending?.id == 4)   // "3 gün"
    }

    @Test("Aynı bırakma için kutlanmış taş bir daha kutlanmıyor")
    func notTwice() {
        let record = CelebrationRecord(quitDate: quitDate, milestoneID: 4)
        #expect(MilestoneCelebration.pending(elapsed: threeDays, quitDate: quitDate, record: record) == nil)
    }

    @Test("Yeni bir taş geçilince yeniden kutlama")
    func nextMilestone() {
        let record = CelebrationRecord(quitDate: quitDate, milestoneID: 3)
        #expect(MilestoneCelebration.pending(elapsed: threeDays, quitDate: quitDate, record: record)?.id == 4)
    }

    @Test("Bırakma tarihi değişince eski kayıt geçersiz")
    func newAttempt() {
        let record = CelebrationRecord(quitDate: quitDate, milestoneID: 8)
        let restarted = quitDate.addingTimeInterval(400 * 86_400)
        #expect(MilestoneCelebration.pending(elapsed: 25 * 60, quitDate: restarted, record: record)?.id == 0)
    }

    @Test("Salise farkı aynı bırakma sayılıyor")
    func subsecondTolerance() {
        let record = CelebrationRecord(quitDate: quitDate, milestoneID: 4)
        #expect(record.matches(quitDate: quitDate.addingTimeInterval(0.3)))
        #expect(!record.matches(quitDate: quitDate.addingTimeInterval(60)))
    }

    // MARK: - Saklama

    @Test("Kayıt metne dönüp geri okunuyor; bozuk metin nil")
    func rawValueRoundTrip() {
        let record = CelebrationRecord(quitDate: quitDate, milestoneID: 7)
        #expect(CelebrationRecord(rawValue: record.rawValue) == record)
        #expect(CelebrationRecord(rawValue: "") == nil)
        #expect(CelebrationRecord(rawValue: "abc|4") == nil)
        #expect(CelebrationRecord(rawValue: "1|2|3") == nil)
    }

    // MARK: - Konfeti

    @Test("Konfeti Figma'daki 10 parça; hepsi kartın içinde ve 1,2 sn bütçesinde bitiyor")
    func confettiBudget() {
        let pieces = ConfettiPiece.figma
        #expect(pieces.count == 10)
        #expect(pieces.allSatisfy { (0...1).contains($0.x) && (1...6).contains($0.chart) })
        let last = pieces.map(\.delay).max() ?? 0
        #expect(last + ConfettiPiece.flightDuration <= DS.Motion.celebrateMax)
    }

    // MARK: - Kontrast

    @Test("Kart yazıları milestone zemininde okunuyor", arguments: [ColorScheme.light, .dark])
    @MainActor
    func contrast(scheme: ColorScheme) {
        #expect(ColorContrast.ratio(.featureMilestoneOnSubtle, on: .featureMilestoneSubtle, scheme) >= 4.5)
        #expect(ColorContrast.ratio(.labelPrimary, on: .featureMilestoneSubtle, scheme) >= 4.5)
        #expect(ColorContrast.ratio(.labelSecondary, on: .featureMilestoneSubtle, scheme) >= 4.5)
    }

    // MARK: - Bildirim

    @Test("Kilometre taşı bildirimi Bugün'ün köküne açılıyor, açık sayfa kapanıyor")
    @MainActor
    func milestoneLink() {
        let router = AppRouter()
        router.selectedTab = .insights
        router.todayPath = [.airQuality]
        router.isLoggingCraving = true

        router.open(.milestones)

        #expect(router.selectedTab == .today)
        #expect(router.todayPath.isEmpty)
        #expect(!router.isLoggingCraving)
    }

    @Test("Pofi bağlantısı Bugün'ün kökünde pencereyi açıyor")
    @MainActor
    func recoveryLink() {
        let router = AppRouter()
        router.selectedTab = .journal
        router.todayPath = [.airQuality]
        router.isLoggingCraving = true

        router.open(.recovery)

        #expect(router.selectedTab == .today)
        #expect(router.todayPath.isEmpty)
        #expect(!router.isLoggingCraving)
        #expect(router.isShowingRecovery)
    }
}
