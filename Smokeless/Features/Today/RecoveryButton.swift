//
//  RecoveryButton.swift
//  Smokeless
//

import SwiftUI
import SwiftData

/// Bugün'ün sağ üstünde yüzen isli Pofi (Faz 11 Parça 5). `TodayTab` onu gezinme
/// yığınının üstüne katman olarak koyuyor; dokununca pencereyi router açıyor, `RootView`
/// gösteriyor.
///
/// Verisini kendisi topluyor (`CounterCard`'ın tersine): bırakma zamanı süren denemeden,
/// geçmiş ve görülen mesaj `@AppStorage`'dan. Kuralların hepsi `LungRecovery`'de; burada
/// yalnızca girdiler toplanıp butona veriliyor.
struct RecoveryButton: View {
    @Environment(AppRouter.self) private var router

    @Query(sort: \QuitAttempt.startDate, order: .reverse)
    private var attempts: [QuitAttempt]

    @AppStorage(StorageKey.smokingHistory) private var history = StorageDefault.smokingHistory
    @AppStorage(StorageKey.recoveryMessageSeen) private var seenKey = ""

    var body: some View {
        // Dakikada bir yeterli: renk 90 günde değişiyor, mesaj gün sınırlarında.
        TimelineView(.everyMinute) { context in
            if let recovery, recovery.showsButton(at: context.date, seenKey: seenKey) {
                FloatingPofiButton(
                    "Pofi’nin iyileşmesi",
                    soot: recovery.soot(at: context.date),
                    mood: recovery.mood(at: context.date),
                    progress: recovery.progress(at: context.date),
                    hasNews: recovery.hasNewMessage(at: context.date, seenKey: seenKey)
                ) {
                    router.isShowingRecovery = true
                }
                .accessibilityHint(Text("Pofi’nin mesajını açar"))
                .transition(.opacity)
            }
        }
    }

    /// Deneme henüz açılmadıysa (ilk karede `.task` çalışmamış olabilir) buton yok.
    private var recovery: LungRecovery? {
        attempts.first(where: \.isActive).map { LungRecovery(history: history, quitDate: $0.startDate) }
    }
}

extension LungRecovery {
    /// Pofi'nin yüzü: iyileşirken mutlu, iyileşince kutluyor. Kural değil görünüm kararı;
    /// o yüzden `Core`'da değil burada (`Core` tasarım sistemini tanımıyor).
    func mood(at now: Date) -> PofiMood {
        isHealed(at: now) ? .celebrate : .happy
    }
}
