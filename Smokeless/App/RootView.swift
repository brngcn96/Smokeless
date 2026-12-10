//
//  RootView.swift
//  Smokeless
//

import SwiftUI

/// Uygulamanın kök view'ı — sekme çubuğu ve global sheet'ler burada.
struct RootView: View {

    @State private var router = AppRouter()

    /// Bildirime dokunulunca açılacak ekranı taşıyor (`SmokelessApp` koyuyor).
    @Environment(AppDelegate.self) private var appDelegate

    /// Günün sözü. `RootView` sahibi, environment üzerinden dağıtılıyor —
    /// `AppRouter` ile aynı desen.
    @State private var motivation = MotivationStore()
    @State private var airQuality = AirQualityStore()
    /// Bildirim izni ve planlama. Ayarlar izni buradan okuyor, `NotificationSync`
    /// planı buradan yazıyor.
    @State private var notifications = NotificationScheduler()

    /// Tanıtım bitti mi (Faz 11). Kapalıyken tanıtım sekmelerin üstünde tam ekran.
    @AppStorage(StorageKey.onboardingCompleted) private var onboardingCompleted = false
    /// Tanıtım katmanı Reduce Motion'da kaymıyor, soluyor.
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        TabView(selection: $router.selectedTab) {
            // `Tab(value:)` iOS 18 ile geldi. Eskiden `.tabItem { Label(...) }`
            // yazıp `.tag(...)` iliştiriyorduk; yeni API'de etiket ve seçim değeri
            // aynı yerde, yanlışlıkla tag koymayı unutma ihtimali yok.
            Tab(AppTab.today.title, systemImage: AppTab.today.systemImage, value: AppTab.today) {
                TodayTab()
            }

            Tab(AppTab.journal.title, systemImage: AppTab.journal.systemImage, value: AppTab.journal) {
                JournalTab()
            }
            
            Tab(AppTab.insights.title, systemImage: AppTab.insights.systemImage, value: AppTab.insights) {
                InsightsTab()
            }
        }
        .modifier(TabBarChrome())
        // Bekleyen bildirimleri tercihlere, bırakma anına ve izne bağlı tutuyor.
        // Scheduler'ı environment'tan okuduğu için `.environment(notifications)`'tan
        // önce (içeride) duruyor.
        .modifier(NotificationSync())
        // "İstek geldi" sayfası sekmelerden bağımsız, uygulamanın her yerinden
        // açılabiliyor; durumu router'da (bildirimden de açılabilsin diye).
        .sheet(isPresented: $router.isLoggingCraving) {
            CravingLoggerView()
        }
        // Tanıtım açıkken sekmeler VoiceOver'dan gizli. Katman bir sunum
        // (presentation) değil; `fullScreenCover`'da sistemin yaptığını burada biz
        // yapıyoruz.
        .accessibilityHidden(isShowingOnboarding)
        // İsli Pofi'nin penceresi (Faz 11 Parça 5): Bugün'deki yüzen buton açıyor. Sekmelerin
        // ve sekme çubuğunun üstünde ortada; tanıtım katmanının altında.
        .modalDialog(isPresented: $router.isShowingRecovery) {
            RecoveryDialog()
        }
        // Tanıtım ve ilk kurulum: sekmelerin üstünde bir katman. Önce
        // `fullScreenCover`'dı; temiz kurulumda ilk karede Bugün görünüyor, örtü
        // ancak ondan sonra aşağıdan kayıyordu (sunum ilk çizimden sonra başlıyor).
        // Katman ilk karede zaten yerinde. Sekmeler yine altta kurulu (Bugün
        // denemeyi açıyor, fotoğraf adımı ona yazıyor); akış bitince katman aşağı
        // kayıp girilen değerlerle dolu Bugün'ü açıyor. Aşağı kaydırarak
        // kapatılamıyor; tek çıkış akışın sonu.
        // Environment'tan okuduğu scheduler ve router için `.environment`'lardan önce.
        .overlay {
            ZStack {
                if isShowingOnboarding {
                    OnboardingView()
                        .transition(reduceMotion ? .opacity : .move(edge: .bottom))
                }
            }
            .animation(DS.Motion.smooth, value: isShowingOnboarding)
        }
        .environment(router)
        .environment(motivation)
        .environment(airQuality)
        .environment(notifications)
        // `smokeless://...` adresiyle açılış: Safari, başka bir uygulama ya da
        // `simctl openurl`. Faz 12'de widget'a dokunmak da bu kapıdan geçecek.
        // Tanınmayan adres sessizce yok sayılıyor.
        .onOpenURL { url in
            guard let link = DeepLink(url: url) else { return }
            router.open(link)
        }
        // Bildirime dokunma. `initial: true`: uygulama kapalıyken dokunulduysa
        // bağlantı bu view kurulmadan önce gelmiş olabilir; ilk değer de işleniyor.
        .onChange(of: appDelegate.pendingLink, initial: true) { _, link in
            guard let link else { return }
            router.open(link)
            appDelegate.pendingLink = nil
        }
    }

    /// Katmanı yalnızca `OnboardingView` kaldırıyor, bayrağı açarak.
    private var isShowingOnboarding: Bool { !onboardingCompleted }
}

// MARK: - Tab bar görünümü

/// Sekme çubuğunun iOS 26'ya özel davranışlarını uygular, eski sürümlerde makul bir
/// alternatif gösterir.
///
/// Bunu neden ayrı bir `ViewModifier` yaptık: `if #available` bloğunu doğrudan `body`
/// içine yazsan `TabView`'ın kendisi iki farklı dala girerdi ve SwiftUI onları **farklı
/// view'lar** sayardı — sürüm dalları arasında geçiş olmasa da bu, durumun (state)
/// beklenmedik şekilde sıfırlanmasına yol açan klasik bir hatadır. Modifier olarak
/// sarınca dallanma `TabView`'ın dışında kalıyor, kimliği bozulmuyor.
private struct TabBarChrome: ViewModifier {
    @Environment(AppRouter.self) private var router

    func body(content: Content) -> some View {
        if #available(iOS 26.1, *) {
            content
                // Aşağı kaydırınca sekme çubuğu küçülüp içeriğe yer açar.
                .tabBarMinimizeBehavior(.onScrollDown)
                // `isEnabled:` accessory'yi tamamen kaldırıyor. Modifier hep uygulandığı
                // için `TabView`'ın kimliği bozulmuyor — koşulu dışarı alsaydık
                // `_ConditionalContent` üretir, her geçişte sekmeler sıfırlanırdı.
                .tabViewBottomAccessory(isEnabled: router.isAtRoot) {
                    CravingButton { router.isLoggingCraving = true }
                }
        } else if #available(iOS 26.0, *) {
            // 26.0'da `isEnabled:` aşırı yüklemesi yok; accessory her ekranda görünür.
            content
                .tabBarMinimizeBehavior(.onScrollDown)
                .tabViewBottomAccessory {
                    CravingButton { router.isLoggingCraving = true }
                }
        } else {
            // iOS 18–25: bottom accessory yok. Kendi yüzen butonumuzu güvenli alana
            // ekliyoruz — `safeAreaInset` içeriğin altını da otomatik olarak açıyor,
            // yani liste kaydırınca butonun altında kalmıyor.
            content
                .safeAreaInset(edge: .bottom, spacing: 0) {
                    if router.isAtRoot {
                        CravingButton(showsBackground: true) { router.isLoggingCraving = true }
                            .padding(.horizontal, DS.Space.lg)
                            .padding(.bottom, DS.Space.xs)
                    }
                }
        }
    }
}

#Preview {
    // Önizlemede `SmokelessApp` çalışmıyor; delegeyi environment'a biz koyuyoruz.
    RootView()
        .environment(AppDelegate())
}
