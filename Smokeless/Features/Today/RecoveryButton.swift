//
//  RecoveryButton.swift
//  Smokeless
//

import SwiftUI
import SwiftData


/// Bugün'ün sağ üstünde yüzen isli Pofi (Faz 11 Parça 5–6). `TodayTab` onu gezinme
/// yığınının üstüne katman olarak koyuyor; dokununca pencereyi router açıyor, `RootView`
/// gösteriyor.
///
/// İki işi daha var:
/// - İlk açılışta (pencere hiç açılmadı) butonu zıplatıp "Bana dokun!" diyor.
/// - Yeni bir kilometre taşı geçilince pencereyi kendiliğinden açıyor. Taş, uygulama
///   açıkken de (dakikalık zaman çizelgesi) geçilebilir, kapalıyken de (açılışta).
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
    @AppStorage(StorageKey.onboardingCompleted) private var onboardingCompleted = false

    var body: some View {
        // Dakikada bir yeterli: en sık taşlar bile dakikalar arayla.
        TimelineView(.everyMinute) { context in
            if let recovery, recovery.showsButton(at: context.date, seenKey: seenKey) {
                FloatingPofiButton(
                    "Pofi’nin iyileşmesi",
                    soot: recovery.soot(at: context.date),
                    mood: recovery.mood(at: context.date),
                    progress: recovery.progress(at: context.date),
                    attention: attention(recovery, now: context.date)
                ) {
                    router.isShowingRecovery = true
                }
                .accessibilityHint(Text("Pofi’nin mesajını açar"))
                .transition(.opacity)
                // Kimlik "açılmalı mı?" sorusunun cevabı: değişince eski görev iptal,
                // yenisi başlıyor. Yeni taş, sekmeye dönüş ya da tanıtımın bitişi tetikler.
                .task(id: wantsAutoOpen(recovery, now: context.date)) {
                    await openIfNeeded(recovery)
                }
            }
        }
    }

    /// Deneme henüz açılmadıysa (ilk karede `.task` çalışmamış olabilir) buton yok.
    private var recovery: LungRecovery? {
        attempts.first(where: \.isActive).map { LungRecovery(history: history, quitDate: $0.startDate) }
    }

    private func attention(_ recovery: LungRecovery, now: Date) -> FloatingPofiButton.Attention {
        if recovery.needsIntro(seenKey: seenKey) { return .intro }
        return recovery.hasNewMessage(at: now, seenKey: seenKey) ? .news : .none
    }

    /// Kural (`opensAutomatically`) ve ekranın durumu: kullanıcı Bugün'ün kökünde, önünde
    /// tanıtım, istek sayfası ya da pencerenin kendisi yok. (Buton yalnızca kökte var.)
    private func wantsAutoOpen(_ recovery: LungRecovery, now: Date) -> Bool {
        recovery.opensAutomatically(at: now, seenKey: seenKey)
            && onboardingCompleted
            && router.selectedTab == .today
            && !router.isLoggingCraving
            && !router.isShowingRecovery
    }

    /// Ekran yerine otursun diye kısa bir bekleme; bu arada durum değişirse (`.task(id:)`
    /// görevi iptal eder) açılmıyor.
    private func openIfNeeded(_ recovery: LungRecovery) async {
        guard wantsAutoOpen(recovery, now: .now) else { return }
        try? await Task.sleep(for: .milliseconds(700))
        guard !Task.isCancelled, wantsAutoOpen(recovery, now: .now) else { return }
        router.isShowingRecovery = true
    }
}

extension LungRecovery {
    /// Pofi'nin yüzü: iyileşirken mutlu, iyileşince kutluyor. Kural değil görünüm kararı;
    /// o yüzden `Core`'da değil burada (`Core` tasarım sistemini tanımıyor).
    func mood(at now: Date) -> PofiMood {
        isHealed(at: now) ? .celebrate : .happy
    }
}
