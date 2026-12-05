//
//  NotificationScheduler.swift
//  Smokeless
//
//  Created by Baran Göcen on 5.12.2026.
//

import Foundation
import OSLog
import UserNotifications

// MARK: - İzin

/// Bildirim izninin uygulamayı ilgilendiren hâli.
///
/// Sistemin `UNAuthorizationStatus`'unda beş durum var; Ayarlar ekranının bilmesi
/// gereken üç tane: henüz sorulmadı (sorabiliriz), reddedildi (artık yalnızca Ayarlar
/// uygulamasına yönlendirebiliriz), izin var.
nonisolated enum NotificationPermission: Equatable, Sendable {
    case notDetermined
    case denied
    case allowed

    init(_ status: UNAuthorizationStatus) {
        switch status {
        // `.provisional`: kullanıcıya sorulmadan verilen "sessiz" izin, bildirim
        // yalnızca Bildirim Merkezi'ne düşer. `.ephemeral`: App Clip'lere özel.
        // İkisinde de planlamak işe yarıyor.
        case .authorized, .provisional, .ephemeral:
            self = .allowed
        case .denied:
            self = .denied
        case .notDetermined:
            self = .notDetermined
        @unknown default:
            // Gelecekte eklenecek bir durum. Yeniden sormak zararsız: karar
            // verilmişse sistem pencere göstermeden mevcut cevabı döndürür.
            self = .notDetermined
        }
    }
}

// MARK: - Planlayıcı

/// `UNUserNotificationCenter` ile uygulama arasındaki tek kapı.
///
/// İş bölümü: `NotificationPlan` "hangi bildirimler beklemede olmalı?" sorusunu
/// cevaplıyor, bu tip cevabı sisteme yazıyor. Hangi bildirimin neden planlandığını
/// bilmiyor; bu yüzden plan değiştiğinde buraya dokunmak gerekmiyor.
///
/// `AirQualityStore` gibi `@Observable`: Ayarlar ekranı izin durumunu buradan okuyacak.
@Observable
final class NotificationScheduler {

    private(set) var permission: NotificationPermission = .notDetermined

    @ObservationIgnored private let center: UNUserNotificationCenter
    @ObservationIgnored private let logger = Logger(
        subsystem: "com.barangocen.smokeless",
        category: "notifications"
    )
    /// Her `apply(_:now:)` çağrısında bir artıyor. Bir çağrı `await`'ten döndüğünde
    /// sayı değişmişse araya daha yeni bir çağrı girmiş demektir; eskisi yarıda bırakır.
    @ObservationIgnored private var generation = 0

    init(center: UNUserNotificationCenter = .current()) {
        self.center = center
    }

    /// İzin durumunu sistemden yeniden okur.
    ///
    /// Kullanıcı izni Ayarlar uygulamasından da değiştirebiliyor ve uygulamaya bundan
    /// haber gelmiyor. Bu yüzden durum önbellekte bekletilmiyor, her ihtiyaçta soruluyor.
    func refreshPermission() async {
        let settings = await center.notificationSettings()
        permission = NotificationPermission(settings.authorizationStatus)
    }

    /// İzin ister ve sonucu döndürür.
    ///
    /// Sistem penceresi ömür boyu bir kez, durum `.notDetermined` iken çıkıyor. Sonraki
    /// çağrılar pencere göstermeden mevcut kararı döndürüyor; reddedilen izni geri
    /// almanın tek yolu Ayarlar uygulaması.
    @discardableResult
    func requestPermission() async -> NotificationPermission {
        do {
            _ = try await center.requestAuthorization(options: [.alert, .sound])
        } catch {
            logger.error("İzin isteği başarısız: \(error.localizedDescription, privacy: .public)")
        }
        await refreshPermission()
        return permission
    }

    /// Bekleyen bildirimleri plana eşitler: hepsini siler, plandakileri ekler.
    ///
    /// "Ne değişti?" diye bakmak yerine her seferinde baştan kurmak: 12 bildirim için
    /// ucuz, ve eski bir planın artığı beklemede kalamıyor.
    func apply(_ plan: NotificationPlan, now: Date = .now) async {
        generation += 1
        let current = generation

        await refreshPermission()
        guard current == generation else { return }

        // İzin olmasa da siliniyor: kapatılan hatırlatıcı beklemede kalmasın.
        center.removeAllPendingNotificationRequests()
        guard permission == .allowed else { return }

        for notification in plan.notifications(at: now) {
            do {
                try await center.add(notification.request(at: now))
            } catch {
                logger.error("\(notification.id, privacy: .public) planlanamadı: \(error.localizedDescription, privacy: .public)")
            }
            guard current == generation else { return }
        }
    }
}

// MARK: - Sisteme çeviri

nonisolated extension PlannedNotification {

    /// Bağlantının adresinin `userInfo`'da tutulduğu anahtar.
    static let linkKey = "link"

    /// Sistemin anladığı bildirim isteği.
    ///
    /// Metinler burada, planlama anında yerelleştiriliyor; bildirim çaldığında değil.
    /// Uygulama öne her geldiğinde yeniden planlandığı için dil değişince en geç bir
    /// sonraki açılışta düzeliyor.
    func request(at now: Date) -> UNNotificationRequest {
        let content = UNMutableNotificationContent()
        content.title = String(localized: title)
        content.body = String(localized: body)
        content.sound = .default
        // `userInfo` property list'e çevrilebilen değerler istiyor; enum'ın kendisi
        // değil, adresi konuyor. Okurken `DeepLink(url:)` kapısından geçecek.
        content.userInfo = [Self.linkKey: link.url.absoluteString]

        return UNNotificationRequest(
            identifier: id,
            content: content,
            trigger: trigger.systemTrigger(now: now)
        )
    }

    /// Dokunulan bildirimin `userInfo`'sundan bağlantıyı geri okur.
    /// Anahtar yoksa ya da adres tanınmıyorsa `nil`.
    static func link(from userInfo: [AnyHashable: Any]) -> DeepLink? {
        guard let address = userInfo[linkKey] as? String,
              let url = URL(string: address)
        else { return nil }
        return DeepLink(url: url)
    }
}

nonisolated extension PlannedNotification.Trigger {

    func systemTrigger(now: Date) -> UNNotificationTrigger {
        switch self {
        case let .daily(hour, minute):
            // Yalnızca saat ve dakika: her gün o saatle eşleşiyor. Duvar saati
            // mantığı, saat dilimi değişince yerel 20:00'de çalmaya devam ediyor.
            UNCalendarNotificationTrigger(
                dateMatching: DateComponents(hour: hour, minute: minute),
                repeats: true
            )
        case let .once(date):
            // Kilometre taşı mutlak bir an: bırakmanın tam 8 saat sonrası. Takvim
            // tetikleyicisi saat dilimi değişince kayardı; süre tetikleyicisi kaymıyor.
            // Süre sıfır ya da negatifse sistem çalışma anında hata fırlatıp uygulamayı
            // kapatıyor; plan geçmişi zaten elese de alt sınır burada da duruyor.
            UNTimeIntervalNotificationTrigger(
                timeInterval: max(date.timeIntervalSince(now), 1),
                repeats: false
            )
        }
    }
}

// MARK: - Geliştirici araçları

#if DEBUG
/// Ayarlar'daki Geliştirici bölümü için. Simülatörde bekleyen bildirimleri gösteren
/// bir araç yok; bunlar planın sisteme gerçekten yazıldığını görmenin yolu.
/// (Aynı dosyada olduğu için `private` olan `center`'a erişebiliyor.)
extension NotificationScheduler {

    /// Sistemde bekleyen bildirimlerin kimlikleri.
    func pendingIdentifiers() async -> [String] {
        await center.pendingNotificationRequests().map(\.identifier).sorted()
    }

    /// Planın dışında, birkaç saniye sonra çalan deneme bildirimi: teslimatı ve
    /// dokunmayı saatlerce beklemeden denemek için. Kilometre taşıyla aynı yoldan
    /// geçiyor (`request(at:)`, süre tetikleyicisi, `userInfo`'daki bağlantı).
    func scheduleTestNotification(after seconds: TimeInterval = 5) async {
        let now = Date.now
        let test = PlannedNotification(
            id: "debug-test",
            title: "Deneme bildirimi",
            body: "Dokununca Kilometre Taşları açılmalı.",
            trigger: .once(now.addingTimeInterval(seconds)),
            link: .milestones
        )
        do {
            try await center.add(test.request(at: now))
        } catch {
            logger.error("Deneme bildirimi planlanamadı: \(error.localizedDescription, privacy: .public)")
        }
    }
}
#endif
