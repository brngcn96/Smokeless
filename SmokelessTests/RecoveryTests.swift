//
//  RecoveryTests.swift
//  SmokelessTests
//

import Testing
import Foundation
import SwiftUI
@testable import Smokeless

/// Faz 11 Parça 5–6: isli Pofi. Sigara geçmişinin başlangıç isi, kilometre taşı başına bir
/// renk adımı, taş başına bir mesaj ve anahtarları, uzaktan gelen metnin önceliği, butonun
/// "yeni" işareti, ilk tanışma, pencerenin kendiliğinden açılması ve isli paletin yüzü
/// okunur tutması.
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

    /// `n`. taşın tam anı (0'dan sayılıyor).
    private func milestone(_ index: Int) -> Date {
        quit + HealthMilestone.all[index].after
    }

    @Test("Bırakma anında başlangıç isi; son taşta (10 yıl) pembe ve öyle kalıyor")
    func endpoints() {
        let last = HealthMilestone.all.count - 1
        for history in SmokingHistory.allCases {
            let recovery = recovery(history)
            #expect(recovery.soot(at: quit) == history.initialSoot)
            #expect(recovery.progress(at: quit) == 0)
            #expect(!recovery.isHealed(at: milestone(last) - 1))
            #expect(recovery.soot(at: milestone(last)) == 0)
            #expect(recovery.progress(at: milestone(last)) == 1)
            #expect(recovery.isHealed(at: milestone(last)))
            #expect(recovery.soot(at: milestone(last) + 400 * day) == 0)
        }
    }

    @Test("Pofi her taşta eşit bir adım açılıyor, iki taş arasında değişmiyor")
    func stepsPerMilestone() {
        let recovery = recovery()
        let count = Double(HealthMilestone.all.count)

        for index in HealthMilestone.all.indices {
            let at = milestone(index)
            // Taştan bir saniye önce bir önceki adımda, taşta bir sonrakinde.
            #expect(recovery.reachedCount(at: at - 1) == index, "\(index). taş")
            #expect(recovery.reachedCount(at: at) == index + 1, "\(index). taş")
            #expect(abs(recovery.progress(at: at) - Double(index + 1) / count) < 0.000_1)
            #expect(recovery.soot(at: at) < recovery.soot(at: at - 1), "\(index). taş")
            #expect(recovery.latestMilestone(at: at)?.id == HealthMilestone.all[index].id)
        }

        // İki taş arasında (24 saat ile 48 saat) is sabit.
        #expect(recovery.soot(at: milestone(2) + 1) == recovery.soot(at: milestone(3) - 1))
    }

    @Test("Sıradaki taş; hepsi geçilince yok")
    func nextMilestone() {
        let recovery = recovery()
        #expect(recovery.nextMilestone(at: quit)?.id == 0)
        #expect(recovery.nextMilestone(at: milestone(0))?.id == 1)
        #expect(recovery.nextMilestone(at: milestone(HealthMilestone.all.count - 1)) == nil)
    }

    @Test("Bırakma tarihi gelecekteyse iyileşme başlamamış")
    func futureQuitDate() {
        let recovery = recovery(.oneYear)
        #expect(recovery.progress(at: quit - day) == 0)
        #expect(recovery.soot(at: quit - day) == SmokingHistory.oneYear.initialSoot)
        #expect(recovery.latestMilestone(at: quit - day) == nil)
        #expect(recovery.nextMilestone(at: quit - day)?.id == 0)
        #expect(recovery.message(at: quit - day) == .start)
    }

    // MARK: - Mesajlar

    @Test("Her taşın tam bir mesajı var; taşsız tek mesaj start, sonuncusu iyileşme")
    func oneMessagePerMilestone() {
        let ids = RecoveryMessage.allCases.compactMap(\.milestoneID)
        #expect(ids == HealthMilestone.all.map(\.id))
        #expect(RecoveryMessage.allCases.filter { $0.milestoneID == nil } == [.start])
        #expect(RecoveryMessage.allCases.last == .healed)
        #expect(RecoveryMessage.healed.milestoneID == HealthMilestone.all.last?.id)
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

    @Test("Mesaj son geçilen taşınki; taş sınırında değişiyor")
    func currentMessage() {
        let recovery = recovery()
        #expect(recovery.message(at: quit) == .start)
        #expect(recovery.message(at: milestone(0) - 1) == .start)
        #expect(recovery.message(at: milestone(0)) == .minutes20)
        #expect(recovery.message(at: milestone(2)) == .day1)
        #expect(recovery.message(at: milestone(3) - 1) == .day1)
        #expect(recovery.message(at: milestone(7)) == .months3)
        #expect(recovery.message(at: milestone(10) + 500 * day) == .healed)
        // Bilinmeyen kimlik (taş eklendi, mesajı unutuldu) start'a düşüyor, çökmüyor.
        #expect(RecoveryMessage.current(milestoneID: 99) == .start)
    }

    @Test("Her mesajın yerel bir metni var; hiçbiri süre vaat etmiyor")
    func defaultTexts() {
        for message in RecoveryMessage.allCases {
            let text = String(localized: message.defaultText)
            #expect(!text.isEmpty, "\(message)")
            #expect(!text.localizedCaseInsensitiveContains("üç ay"), "\(message)")
            #expect(!text.contains("90 gün"), "\(message)")
        }
    }

    @Test("Uzaktan gelen boş olmayan metin yerelin önüne geçiyor; boşsa ya da yoksa yerel")
    func catalog() {
        let local = RecoveryMessageCatalog()
        #expect(local.text(for: .day1) == String(localized: RecoveryMessage.day1.defaultText))

        let remote = RecoveryMessageCatalog(overrides: [
            "recovery_message_day_1": "  Uzaktan gelen metin \n",
            "recovery_message_start": "   ",
            "baska_bir_anahtar": "Yok sayılır",
        ])
        #expect(remote.text(for: .day1) == "Uzaktan gelen metin")
        #expect(remote.text(for: .start) == String(localized: RecoveryMessage.start.defaultText))
        #expect(remote.text(for: .healed) == String(localized: RecoveryMessage.healed.defaultText))
    }

    // MARK: - Buton ve pencere

    @Test("Yeni mesaj işareti: açılınca kalkıyor, yeni taşta geri geliyor")
    func newMessage() {
        let recovery = recovery()
        #expect(recovery.hasNewMessage(at: quit, seenKey: ""))
        #expect(!recovery.hasNewMessage(at: quit, seenKey: RecoveryMessage.start.rawValue))
        #expect(recovery.hasNewMessage(at: milestone(0), seenKey: RecoveryMessage.start.rawValue))
        #expect(!recovery.hasNewMessage(at: milestone(0) + 60, seenKey: RecoveryMessage.minutes20.rawValue))
    }

    @Test("İlk tanışma: pencere hiç açılmadıysa buton çağırıyor, kendiliğinden açılmıyor")
    func intro() {
        let recovery = recovery()
        #expect(recovery.needsIntro(seenKey: ""))
        #expect(!recovery.needsIntro(seenKey: RecoveryMessage.start.rawValue))
        // Taşlar geçilmiş olsa da ilk açılış kullanıcının dokunuşuyla.
        #expect(!recovery.opensAutomatically(at: milestone(4), seenKey: ""))
    }

    @Test("Yeni taşta pencere kendiliğinden açılıyor; görülünce bir daha açılmıyor")
    func opensAutomatically() {
        let recovery = recovery()
        let start = RecoveryMessage.start.rawValue
        // Taştan önce açılacak bir şey yok.
        #expect(!recovery.opensAutomatically(at: quit + 60, seenKey: start))
        #expect(recovery.opensAutomatically(at: milestone(0), seenKey: start))
        #expect(!recovery.opensAutomatically(at: milestone(0), seenKey: RecoveryMessage.minutes20.rawValue))
        // Uygulama günlerce açılmadıysa birkaç taş atlanmış olabilir: yalnızca sonuncusu.
        #expect(recovery.opensAutomatically(at: milestone(5) + day, seenKey: RecoveryMessage.minutes20.rawValue))
        #expect(!recovery.opensAutomatically(at: milestone(5) + day, seenKey: RecoveryMessage.weeks2.rawValue))
    }

    @Test("Buton iyileşip son mesaj görülünce kalkıyor; yeniden başlayınca geri geliyor")
    func buttonVisibility() {
        let recovery = recovery()
        let healed = RecoveryMessage.healed.rawValue
        let last = milestone(HealthMilestone.all.count - 1)
        #expect(recovery.showsButton(at: last, seenKey: RecoveryMessage.years5.rawValue))
        #expect(!recovery.showsButton(at: last, seenKey: healed))
        // Eski denemede son mesaj görülmüştü; yeni bırakma tarihinde iyileşme baştan.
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
