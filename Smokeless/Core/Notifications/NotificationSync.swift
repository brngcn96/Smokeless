//
//  NotificationSync.swift
//  Smokeless
//

import SwiftUI
import SwiftData

/// Bekleyen bildirimleri uygulamanın durumuna bağlı tutan görünmez katman.
///
/// Planın girdileri üç yerde yaşıyor: tercihler `UserDefaults`'ta, bırakma anı
/// SwiftData'da, izin sistemde. Her değişiklikte "şimdi yeniden planla" diye ayrı
/// ayrı çağırmak yerine burada hepsi okunuyor ve plan `.task(id:)`'ye veriliyor:
/// girdilerden biri değişince plan değişiyor, SwiftUI eski görevi iptal edip yenisini
/// başlatıyor. Ayarlar ekranı bildirim planlamayı hiç bilmiyor; yalnızca tercihi
/// yazıyor.
///
/// Uygulama öne her geldiğinde de yeniden yazılıyor: izin iOS Ayarları'nda değişmiş,
/// dil değişmiş ya da sistem bekleyenleri temizlemiş olabilir.
struct NotificationSync: ViewModifier {

    @Environment(NotificationScheduler.self) private var scheduler
    @Environment(\.scenePhase) private var scenePhase

    @AppStorage(StorageKey.reminderEnabled) private var reminderEnabled = StorageDefault.reminderEnabled
    @AppStorage(StorageKey.reminderMinutes) private var reminderMinutes = StorageDefault.reminderMinutes
    @AppStorage(StorageKey.milestoneNotificationsEnabled)
    private var milestonesEnabled = StorageDefault.milestoneNotificationsEnabled

    /// Süren deneme. `QuitAttempt.activeOrNew(in:)` ile aynı sorgu, ama `@Query`:
    /// bırakma anı değişince bu view yeniden hesaplanıyor.
    @Query(
        filter: #Predicate<QuitAttempt> { $0.endDate == nil },
        sort: \QuitAttempt.startDate,
        order: .reverse
    )
    private var activeAttempts: [QuitAttempt]

    func body(content: Content) -> some View {
        content
            .task(id: trigger) {
                // Arka plandayken planlamaya gerek yok; öne gelince zaten çalışacak.
                guard trigger.isActive else { return }
                await scheduler.apply(trigger.plan)
            }
    }

    private var trigger: Trigger {
        Trigger(
            plan: NotificationPlan(
                reminderEnabled: reminderEnabled,
                reminderMinutes: reminderMinutes,
                milestonesEnabled: milestonesEnabled,
                quitDate: activeAttempts.first?.startDate
            ),
            isActive: scenePhase == .active,
            // İzin de tetikliyor: kullanıcı anahtarı açtığında plan hemen yazılıyor
            // ama izin penceresi henüz cevaplanmadığı için hiçbir şey eklenmiyor.
            // İzin verilince durum değişiyor ve plan bu kez gerçekten yazılıyor.
            permission: scheduler.permission
        )
    }

    /// `.task(id:)`'nin izlediği değer: bunlardan biri değişince görev yeniden başlıyor.
    private struct Trigger: Equatable {
        let plan: NotificationPlan
        let isActive: Bool
        let permission: NotificationPermission
    }
}
