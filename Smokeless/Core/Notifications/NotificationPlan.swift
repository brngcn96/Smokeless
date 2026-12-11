//
//  NotificationPlan.swift
//  Smokeless
//
//  Created by Baran Göcen on 5.12.2026.
//

import Foundation

// MARK: - Planlanmış bildirim

/// Sisteme verilecek tek bir yerel bildirimin tarifi: ne zaman çalacak, ne yazacak,
/// dokununca nereye gidecek.
///
/// Davranışı yok, veri (`Endpoint` gibi). Bunu sistemin `UNNotificationRequest`'ine
/// çevirmek `NotificationScheduler`'ın işi; bu tip `UserNotifications`'ı tanımıyor,
/// bu yüzden testte hiçbir izin ya da sistem servisi olmadan karşılaştırılabiliyor.
nonisolated struct PlannedNotification: Equatable, Sendable {

    enum Trigger: Equatable, Sendable {
        /// Her gün aynı saatte, süresiz tekrar.
        case daily(hour: Int, minute: Int)
        /// Bir kez, tam bu anda.
        case once(Date)
    }

    /// Sistemdeki kimlik. Aynı kimlikle yeniden eklenen bildirim eskisinin yerine geçer.
    let id: String
    let title: LocalizedStringResource
    let body: LocalizedStringResource
    let trigger: Trigger
    /// Bildirime dokununca açılacak ekran.
    let link: DeepLink
}

// MARK: - Plan

/// Tercihlerden ve bırakma anından "şu an sistemde hangi bildirimler bekliyor olmalı"
/// listesini çıkaran saf hesap.
///
/// `QuitCalculator` ile aynı ilke: ne ekranı ne bildirim merkezini tanıyor, `now`
/// dışarıdan geliyor. Sistem tarafı her seferinde bekleyenleri silip bu listeyi
/// baştan kuracak; yani plan "ne değişti?" diye sormuyor, yalnızca "ne olmalı?"
/// sorusunu cevaplıyor. Tercih değişti, bırakma tarihi değişti, uygulama öne geldi:
/// hepsinde aynı fonksiyon çağrılıyor, her durum için ayrı güncelleme kodu yok.
///
/// `Equatable`: `NotificationSync` planı `.task(id:)`'ye veriyor; girdilerden biri
/// değişince plan değişiyor ve sisteme yeniden yazılıyor.
nonisolated struct NotificationPlan: Equatable, Sendable {

    var reminderEnabled: Bool
    /// Gece yarısından itibaren dakika; Ayarlar'daki `reminderMinutes` ile aynı birim.
    var reminderMinutes: Int
    var milestonesEnabled: Bool
    /// Süren denemenin başlangıcı. Süren deneme yoksa kilometre taşı bildirimi de yok.
    var quitDate: Date?

    static let dailyReminderID = "daily-reminder"

    static func milestoneID(_ milestone: HealthMilestone) -> String {
        "milestone-\(milestone.id)"
    }

    /// `now` anında planlı olması gereken bildirimler.
    ///
    /// iOS bir uygulama için en fazla 64 bekleyen bildirim tutuyor; burada en çok
    /// 1 + 11 tane var.
    func notifications(at now: Date) -> [PlannedNotification] {
        var result: [PlannedNotification] = []

        if reminderEnabled {
            result.append(dailyReminder)
        }

        if milestonesEnabled, let quitDate {
            for milestone in HealthMilestone.all {
                let fireDate = quitDate.addingTimeInterval(milestone.after)
                // Geçmişteki taş planlanmaz: kullanıcı ona zaten ulaştı ve ekranda
                // gördü; şimdi çalan bir "20 dakika sigarasız" bildirimi yanlış olur.
                guard fireDate > now else { continue }

                result.append(
                    PlannedNotification(
                        id: Self.milestoneID(milestone),
                        title: "\(milestone.title) sigarasız",
                        // Sağlık kazanımı ve Pofi: her taş Pofi'nin rengini bir adım
                        // açıyor (`LungRecovery`), bildirim de bunu söylüyor.
                        body: "\(milestone.detail). Pofi biraz daha iyileşti, rengine bir bak!",
                        trigger: .once(fireDate),
                        // Dokununca İsli Pofi'nin penceresi açılıyor.
                        link: .recovery
                    )
                )
            }
        }

        return result
    }

    private var dailyReminder: PlannedNotification {
        // Sınırda kırp: bozuk bir değer (eski bir sürümden kalma, elle yazılmış)
        // geçersiz bir saat üretmesin. `QuitCalculator`'ın girdilerini kırpmasıyla
        // aynı fikir: arayüzün doğru değer vereceğine güvenme.
        let minutes = min(max(reminderMinutes, 0), 24 * 60 - 1)

        return PlannedNotification(
            id: Self.dailyReminderID,
            title: "Bugün nasıl geçti?",
            body: "Bir istek geldiyse günlüğüne ekle. Direndiğin her an sayılıyor.",
            trigger: .daily(hour: minutes / 60, minute: minutes % 60),
            link: .logCraving
        )
    }
}
