//
//  RecoveryTests.swift
//  SmokelessTests
//

import Testing
import Foundation
import SwiftUI
@testable import Smokeless

/// Faz 11 Parça 5: isli Pofi. Sigara geçmişinin başlangıç isi, 90 günlük iyileşme eğrisi,
/// kalan gün, mesaj aşamaları ve anahtarları, uzaktan gelen metnin önceliği, butonun "yeni"
/// işareti ve isli paletin yüzü okunur tutması.
@Suite("İsli Pofi")
struct RecoveryTests {

    /// Sabit bir bırakma anı: testler saate bağlı kalmasın.
    private let quit = Date(timeIntervalSinceReferenceDate: 786_574_800)
    private let day: TimeInterval = 86_400

    private func recovery(_ history: SmokingHistory = .tenPlusYears) -> LungRecovery {
        LungRecovery(history: history, quitDate: quit)
    }

    // MARK: - Geçmiş

    @Test("Geçmiş uzadıkça Pofi daha isli başlıyor; 10+ yıl en koyu")
    func initialSoot() {
        let values = SmokingHistory.allCases.map(\.initialSoot)
        #expect(values == values.sorted())
        #expect(Set(values).count == values.count)
        #expect(values.allSatisfy { $0 > 0 && $0 <= 1 })
        #expect(SmokingHistory.tenPlusYears.initialSoot == 1)
    }

    @Test("Ham değerler sabit (UserDefaults'taki kayıt bozulmasın), varsayılan 5 yıl")
    @MainActor
    func rawValues() {
        #expect(SmokingHistory.allCases.map(\.rawValue) == ["oneYear", "fiveYears", "tenPlusYears"])
        #expect(StorageDefault.smokingHistory == .fiveYears)
    }

    // MARK: - İyileşme

    @Test("Bırakma anında başlangıç isi, 90. günde pembe; sonrasında pembe kalıyor")
    func endpoints() {
        for history in SmokingHistory.allCases {
            let recovery = recovery(history)
            #expect(recovery.soot(at: quit) == history.initialSoot)
            #expect(recovery.progress(at: quit) == 0)
            #expect(recovery.soot(at: quit + 90 * day) == 0)
            #expect(recovery.progress(at: quit + 90 * day) == 1)
            #expect(recovery.soot(at: quit + 400 * day) == 0)
        }
    }

    @Test("İyileşme başta hızlı: 1. ayda %55, 2. ayda %88; her an bir öncekinden fazla")
    func curve() {
        let recovery = recovery()
        #expect(abs(recovery.progress(at: quit + 30 * day) - 5.0 / 9) < 0.000_1)
        #expect(abs(recovery.progress(at: quit + 60 * day) - 8.0 / 9) < 0.000_1)
        // İlk hafta zamanın payının (7/90) neredeyse iki katı: küçük t'de 1 − (1 − t)² ≈ 2t.
        #expect(recovery.progress(at: quit + 7 * day) > 1.8 * 7.0 / 90)

        var previous = -1.0
        for days in stride(from: 0.0, through: 90, by: 0.5) {
            let progress = recovery.progress(at: quit + days * day)
            #expect(progress > previous, "\(days). gün")
            previous = progress
        }
    }

    @Test("Bırakma tarihi gelecekteyse iyileşme başlamamış")
    func futureQuitDate() {
        let recovery = recovery(.oneYear)
        #expect(recovery.progress(at: quit - day) == 0)
        #expect(recovery.soot(at: quit - day) == SmokingHistory.oneYear.initialSoot)
        #expect(recovery.daysLeft(at: quit - day) == 90)
        #expect(recovery.message(at: quit - day) == .start)
    }

    @Test("Kalan gün yukarı yuvarlanıyor; 90. günde iyileşti")
    func daysLeft() {
        let recovery = recovery()
        #expect(recovery.daysLeft(at: quit) == 90)
        #expect(recovery.daysLeft(at: quit + 0.5 * day) == 90)
        #expect(recovery.daysLeft(at: quit + 89.5 * day) == 1)
        #expect(recovery.daysLeft(at: quit + 90 * day) == 0)
        #expect(!recovery.isHealed(at: quit + 89.9 * day))
        #expect(recovery.isHealed(at: quit + 90 * day))
    }

    // MARK: - Mesajlar

    @Test("Mesajlar zaman sırasıyla dizili; ilki bırakma anında, sonuncusu iyileşince")
    func messageOrder() {
        let starts = RecoveryMessage.allCases.map(\.startsAfter)
        #expect(starts == starts.sorted())
        #expect(Set(starts).count == starts.count)
        #expect(starts.first == 0)
        #expect(RecoveryMessage.allCases.last == .healed)
        #expect(RecoveryMessage.healed.startsAfter == LungRecovery.duration)
    }

    @Test("Anahtarlar benzersiz ve Remote Config parametre adı kuralına uygun")
    func messageKeys() throws {
        let keys = RecoveryMessage.allCases.map(\.rawValue)
        #expect(Set(keys).count == keys.count)
        let rule = try Regex("^[a-z_][a-z0-9_]*$")
        for key in keys {
            #expect(key.wholeMatch(of: rule) != nil, "\(key)")
            #expect(key.hasPrefix("recovery_message_"), "\(key)")
        }
    }

    @Test("Geçen süreye göre mesaj, aşama sınırlarında")
    func currentMessage() {
        #expect(RecoveryMessage.current(elapsed: 0) == .start)
        #expect(RecoveryMessage.current(elapsed: day - 1) == .start)
        #expect(RecoveryMessage.current(elapsed: day) == .firstDay)
        #expect(RecoveryMessage.current(elapsed: 3 * day) == .threeDays)
        #expect(RecoveryMessage.current(elapsed: 7 * day) == .oneWeek)
        #expect(RecoveryMessage.current(elapsed: 29.9 * day) == .twoWeeks)
        #expect(RecoveryMessage.current(elapsed: 89 * day) == .finalDays)
        #expect(RecoveryMessage.current(elapsed: 90 * day) == .healed)
        #expect(RecoveryMessage.current(elapsed: 500 * day) == .healed)
    }

    @Test("Her mesajın yerel bir metni var")
    func defaultTexts() {
        for message in RecoveryMessage.allCases {
            #expect(!String(localized: message.defaultText).isEmpty, "\(message)")
        }
    }

    @Test("Uzaktan gelen boş olmayan metin yerelin önüne geçiyor; boşsa ya da yoksa yerel")
    func catalog() {
        let local = RecoveryMessageCatalog()
        #expect(local.text(for: .oneWeek) == String(localized: RecoveryMessage.oneWeek.defaultText))

        let remote = RecoveryMessageCatalog(overrides: [
            "recovery_message_week_1": "  Uzaktan gelen metin \n",
            "recovery_message_start": "   ",
            "baska_bir_anahtar": "Yok sayılır",
        ])
        #expect(remote.text(for: .oneWeek) == "Uzaktan gelen metin")
        #expect(remote.text(for: .start) == String(localized: RecoveryMessage.start.defaultText))
        #expect(remote.text(for: .healed) == String(localized: RecoveryMessage.healed.defaultText))
    }

    @Test("Yeni mesaj işareti: açılınca kalkıyor, aşama değişince geri geliyor")
    func newMessage() {
        let recovery = recovery()
        #expect(recovery.hasNewMessage(at: quit, seenKey: ""))
        #expect(!recovery.hasNewMessage(at: quit, seenKey: RecoveryMessage.start.rawValue))
        #expect(recovery.hasNewMessage(at: quit + day, seenKey: RecoveryMessage.start.rawValue))
    }

    @Test("Buton iyileşip \"Başardın\" görülünce kalkıyor; yeniden başlayınca geri geliyor")
    func buttonVisibility() {
        let recovery = recovery()
        let healed = RecoveryMessage.healed.rawValue
        #expect(recovery.showsButton(at: quit + 90 * day, seenKey: RecoveryMessage.finalDays.rawValue))
        #expect(!recovery.showsButton(at: quit + 90 * day, seenKey: healed))
        // Eski denemede "Başardın" görülmüştü; yeni bırakma tarihinde iyileşme baştan.
        #expect(recovery.showsButton(at: quit + 10 * day, seenKey: healed))
    }

    // MARK: - Renk

    @Test("İs 0'da renkler bugünkü pembe Pofi'nin kendisi")
    @MainActor
    func healthyPalette() {
        let palette = PofiPalette(soot: 0)
        #expect(palette.pink == PofiGeometry.Palette.pink)
        #expect(palette.pinkDark == PofiGeometry.Palette.pinkDark)
        #expect(palette.pinkLight == PofiGeometry.Palette.pinkLight)
        #expect(palette.blush == PofiGeometry.Palette.blush)
        #expect(palette.heart == PofiGeometry.Palette.heart)
        #expect(palette.bubble == .white)
    }

    @Test("İs 1'de renkler kömür grisi karşılıkları; aralık dışı değer uca sabitleniyor")
    @MainActor
    func sootyPalette() {
        let palette = PofiPalette(soot: 1)
        // Karışım algısal renk uzayından gidip geliyor; ondalıkta küçük farklar olabilir.
        #expect(isClose(palette.pink, PofiGeometry.Soot.pink))
        #expect(isClose(palette.pinkDark, PofiGeometry.Soot.pinkDark))
        #expect(isClose(palette.bubble, PofiGeometry.Soot.bubble))
        #expect(PofiPalette(soot: 1.7).soot == 1)
        #expect(PofiPalette(soot: -0.2).soot == 0)
    }

    @Test("En isli Pofi'de yüz okunuyor: göz ve ağız gövdeyle en az 3:1")
    @MainActor
    func sootyFaceContrast() {
        let palette = PofiPalette(soot: 1)
        let ratio = ColorContrast.ratio(palette.ink, on: palette.pink, .light)
        #expect(ratio >= 3, "\(ratio)")
    }

    @Test("İs arttıkça gövde koyulaşıyor")
    @MainActor
    func darkensWithSoot() {
        // Beyazla kontrast arttıkça renk koyulaşıyor.
        let contrasts = [0, 0.25, 0.5, 0.75, 1].map {
            ColorContrast.ratio(.white, on: PofiPalette(soot: $0).pink, .light)
        }
        #expect(contrasts == contrasts.sorted())
        #expect(Set(contrasts).count == contrasts.count)
    }

    /// İki rengin, uygulamanın gördüğü sRGB bileşenleri binde 2'den yakın mı?
    @MainActor
    private func isClose(_ a: Color, _ b: Color) -> Bool {
        let environment = EnvironmentValues()
        let x = a.resolve(in: environment)
        let y = b.resolve(in: environment)
        return [x.red - y.red, x.green - y.green, x.blue - y.blue].allSatisfy { abs($0) < 0.002 }
    }
}
