//
//  NotificationTests.swift
//  Smokeless
//
//  Created by Baran Göcen on 5.12.2026.
//


import Testing
import Foundation
import UserNotifications
@testable import Smokeless

// MARK: - Deep link

/// Uygulamanın dışarıdan aldığı her adres bu `init`'ten geçiyor. Yanlış çözülen bir
/// adres ya yanlış ekranı açar ya da hiçbir şey yapmaz; ikisi de testte yakalanmalı.
@Suite("DeepLink")
struct DeepLinkTests {

    @Test("Her bağlantı kendi adresinden geri çözülüyor", arguments: DeepLink.allCases)
    func roundTrip(link: DeepLink) {
        #expect(DeepLink(url: link.url) == link)
    }

    @Test("Adres biçimi şema://host")
    func urlShape() {
        #expect(DeepLink.airQuality.url.absoluteString == "smokeless://air-quality")
        #expect(DeepLink.logCraving.url.absoluteString == "smokeless://log")
    }

    @Test("Şema ve host büyük/küçük harfe duyarsız")
    func caseInsensitive() throws {
        let url = try #require(URL(string: "Smokeless://MILESTONES"))
        #expect(DeepLink(url: url) == .milestones)
    }

    /// `nil` dönen her durum: router'a hiç ulaşmamalı.
    @Test(
        "Tanınmayan adres nil",
        arguments: [
            "smokeless://settings",       // bilinmeyen ekran
            "https://milestones",         // başka şema
            "smokeless:milestones",       // host yok
            "smokeless://"                // boş host
        ]
    )
    func rejects(address: String) throws {
        let url = try #require(URL(string: address))
        #expect(DeepLink(url: url) == nil)
    }

    @Test("Yol ve sorgu host'u değiştirmiyor")
    func ignoresPathAndQuery() throws {
        let url = try #require(URL(string: "smokeless://journal/extra?from=widget"))
        #expect(DeepLink(url: url) == .journal)
    }
}

// MARK: - Bildirim planı

/// `QuitCalculatorTests` ile aynı yaklaşım: sabit bir `now`, sistem servisi yok.
/// Bildirim izni, `UNUserNotificationCenter`, simülatör saati: hiçbiri gerekmiyor.
@Suite("NotificationPlan")
struct NotificationPlanTests {

    private let quitDate = Date(timeIntervalSince1970: 1_700_000_000)

    private func makePlan(
        reminder: Bool = true,
        minutes: Int = 20 * 60,
        milestones: Bool = true
    ) -> NotificationPlan {
        NotificationPlan(
            reminderEnabled: reminder,
            reminderMinutes: minutes,
            milestonesEnabled: milestones,
            quitDate: quitDate
        )
    }

    private func ids(_ notifications: [PlannedNotification]) -> [String] {
        notifications.map(\.id)
    }

    @Test("İkisi de kapalıysa bildirim yok")
    func allOff() {
        let plan = makePlan(reminder: false, milestones: false)
        #expect(plan.notifications(at: quitDate).isEmpty)
    }

    @Test("Hatırlatıcı: her gün, seçilen saatte, kayıt ekranını açıyor")
    func dailyReminder() throws {
        let plan = makePlan(minutes: 8 * 60 + 30, milestones: false)
        let reminder = try #require(plan.notifications(at: quitDate).first)

        #expect(reminder.id == NotificationPlan.dailyReminderID)
        #expect(reminder.trigger == .daily(hour: 8, minute: 30))
        #expect(reminder.link == .logCraving)
    }

    @Test(
        "Bozuk dakika değeri geçerli bir saate kırpılıyor",
        arguments: [
            (2_000, PlannedNotification.Trigger.daily(hour: 23, minute: 59)),
            (-5, .daily(hour: 0, minute: 0))
        ]
    )
    func clampsMinutes(minutes: Int, expected: PlannedNotification.Trigger) throws {
        let plan = makePlan(minutes: minutes, milestones: false)
        let reminder = try #require(plan.notifications(at: quitDate).first)
        #expect(reminder.trigger == expected)
    }

    @Test("25 dakika sonra: 20 dakika taşı geçti, kalan 10 taş planlı")
    func skipsReachedMilestones() throws {
        let now = quitDate.addingTimeInterval(25 * 60)
        let milestones = makePlan(reminder: false).notifications(at: now)

        #expect(milestones.count == HealthMilestone.all.count - 1)
        #expect(!ids(milestones).contains("milestone-0"))

        let first = try #require(milestones.first)
        #expect(first.id == "milestone-1")
        #expect(first.trigger == .once(quitDate.addingTimeInterval(8 * 3_600)))
        #expect(first.link == .recovery)
    }

    @Test("Tam şu an çalacak taş planlanmıyor")
    func milestoneAtNowIsExcluded() {
        let now = quitDate.addingTimeInterval(20 * 60)
        let milestones = makePlan(reminder: false).notifications(at: now)
        #expect(!ids(milestones).contains("milestone-0"))
        #expect(milestones.count == HealthMilestone.all.count - 1)
    }

    @Test("11 yıl sonra planlanacak taş kalmıyor")
    func allMilestonesReached() {
        let now = quitDate.addingTimeInterval(11 * 365 * 86_400)
        #expect(makePlan(reminder: false).notifications(at: now).isEmpty)
    }

    @Test("Süren deneme yoksa yalnızca hatırlatıcı kalıyor")
    func noActiveAttempt() {
        let plan = NotificationPlan(
            reminderEnabled: true,
            reminderMinutes: 20 * 60,
            milestonesEnabled: true,
            quitDate: nil
        )
        #expect(ids(plan.notifications(at: quitDate)) == [NotificationPlan.dailyReminderID])
    }

    @Test("Hepsi açıkken kimlikler benzersiz")
    func uniqueIDs() {
        let all = makePlan().notifications(at: quitDate)
        #expect(all.count == 1 + HealthMilestone.all.count)
        #expect(Set(ids(all)).count == all.count)
    }

    @Test("Taş başlığı süreyi taşıyor")
    func milestoneTitle() throws {
        let now = quitDate.addingTimeInterval(25 * 60)
        let first = try #require(makePlan(reminder: false).notifications(at: now).first)
        #expect(String(localized: first.title) == "8 saat sigarasız")
        #expect(String(localized: first.body).contains("Pofi"))
    }
}


// MARK: - Sisteme çeviri

/// `UNNotificationRequest` yalnızca bir veri nesnesi: kurmak için izin ya da bildirim
/// merkezi gerekmiyor. Sistemin tarafını (gerçekten çalıyor mu) Parça 8'de simülatörde
/// deniyoruz; burada yalnızca doğru isteği kurduğumuzu.
@Suite("Bildirim isteği")
struct NotificationRequestTests {

    private let now = Date(timeIntervalSince1970: 1_700_000_000)

    @Test("Hatırlatıcı her gün aynı saatte tekrar ediyor")
    func dailyTrigger() throws {
        let plan = NotificationPlan(
            reminderEnabled: true,
            reminderMinutes: 8 * 60 + 30,
            milestonesEnabled: false,
            quitDate: nil
        )
        let request = try #require(plan.notifications(at: now).first).request(at: now)
        let trigger = try #require(request.trigger as? UNCalendarNotificationTrigger)

        #expect(request.identifier == NotificationPlan.dailyReminderID)
        #expect(request.content.title == "Bugün nasıl geçti?")
        #expect(trigger.repeats)
        #expect(trigger.dateComponents.hour == 8)
        #expect(trigger.dateComponents.minute == 30)
    }

    @Test("Kilometre taşı kalan süre kadar sonra, bir kez çalıyor")
    func onceTrigger() throws {
        let plan = NotificationPlan(
            reminderEnabled: false,
            reminderMinutes: 0,
            milestonesEnabled: true,
            quitDate: now.addingTimeInterval(-25 * 60)
        )
        let request = try #require(plan.notifications(at: now).first).request(at: now)
        let trigger = try #require(request.trigger as? UNTimeIntervalNotificationTrigger)

        #expect(request.content.title == "8 saat sigarasız")
        #expect(!trigger.repeats)
        #expect(trigger.timeInterval == 8 * 3_600 - 25 * 60)
    }

    @Test("Bağlantı userInfo'dan geri okunuyor", arguments: DeepLink.allCases)
    func linkRoundTrip(link: DeepLink) {
        let planned = PlannedNotification(
            id: "test",
            title: "Başlık",
            body: "Metin",
            trigger: .daily(hour: 9, minute: 0),
            link: link
        )
        let userInfo = planned.request(at: now).content.userInfo
        #expect(PlannedNotification.link(from: userInfo) == link)
    }

    @Test("Bağlantısız ya da bozuk userInfo nil")
    func missingLink() {
        #expect(PlannedNotification.link(from: [:]) == nil)
        #expect(PlannedNotification.link(from: [PlannedNotification.linkKey: 42]) == nil)
        #expect(PlannedNotification.link(from: [PlannedNotification.linkKey: "https://example.com"]) == nil)
    }
}
