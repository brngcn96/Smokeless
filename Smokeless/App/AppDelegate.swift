//
//  AppDelegate.swift
//  Smokeless
//

import UIKit
import UserNotifications

/// SwiftUI'da karşılığı olmayan tek iş için UIKit'in uygulama delegesi: bildirim
/// merkezinin delegesi olmak.
///
/// `SmokelessApp`'teki `@UIApplicationDelegateAdaptor` bu sınıftan bir örnek kurup
/// UIKit'e veriyor. Sınıf `@Observable` olduğu için SwiftUI aynı örneği environment'a
/// da koyuyor; `RootView` onu `@Environment(AppDelegate.self)` ile okuyor.
@Observable
final class AppDelegate: NSObject, UIApplicationDelegate {

    /// Dokunulan bildirimin açmak istediği ekran. `RootView` bunu görünce router'a
    /// iletip `nil`'e çekiyor. Delege router'ı tanımıyor, yalnızca "şu istendi" diyor.
    var pendingLink: DeepLink?

    func application(
        _ application: UIApplication,
        didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]? = nil
    ) -> Bool {
        // Açılış bitmeden atanmalı: uygulama kapalıyken bildirime dokunulduysa sistem
        // dokunmayı açılışın hemen ardından bildiriyor. Delege o anda yoksa kaybolur.
        UNUserNotificationCenter.current().delegate = self
        return true
    }
}

// MARK: - Bildirim merkezi delegesi

/// Metotlar `MainActor`'da ve `async`. Sistem bu metotların Objective-C sürümünü
/// (sonunda `completionHandler` olan) çağırıyor; Swift arada bir köprü kurup bir
/// `Task` başlatıyor, metot bitince `completionHandler`'ı o `Task`'ın bulunduğu
/// thread'de çağırıyor. UIKit bu handler'ın ana thread'de çağrılmasını şart koşuyor
/// (dokunma sonrası ekran görüntüsünü güncelliyor), başka thread'den çağrılırsa
/// uygulama assertion ile kapanıyor.
///
/// Metotlar `nonisolated` olsaydı `Task` arka plandaki havuzda biterdi ve tam bu
/// çökme yaşanırdı. `MainActor` olunca `Task` ana thread'de koşuyor: sistem bizi
/// hangi thread'den çağırırsa çağırsın gövde de handler da ana thread'de.
///
/// Protokol `MainActor` işaretli değil. Uyum yine de derleniyor, çünkü Approachable
/// Concurrency açıkken `MainActor` bir sınıfın uyumu "isolated conformance"
/// (`@MainActor UNUserNotificationCenterDelegate`) olarak çıkarılıyor: bu uyum
/// yalnızca ana thread'den kullanılabilir.
extension AppDelegate: UNUserNotificationCenterDelegate {

    /// Uygulama öndeyken gelen bildirim. Sistemin varsayılanı hiçbir şey göstermemek;
    /// o zaman kullanıcı uygulamadayken çalan "8 saat sigarasız" görünmezdi.
    func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        willPresent notification: UNNotification
    ) async -> UNNotificationPresentationOptions {
        [.banner, .list, .sound]
    }

    /// Bildirime dokunuldu. Zaten ana thread'deyiz, `pendingLink` doğrudan yazılıyor.
    func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        didReceive response: UNNotificationResponse
    ) async {
        let userInfo = response.notification.request.content.userInfo
        guard let link = PlannedNotification.link(from: userInfo) else { return }
        pendingLink = link
    }
}
