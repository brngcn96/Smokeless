//
//  RootView.swift
//  Smokeless
//

import SwiftUI

/// Uygulamanın kök view'ı — sekme çubuğu ve global sheet'ler burada.
struct RootView: View {

    @State private var router = AppRouter()

    /// "İstek geldi" sheet'i. Sekmelerden bağımsız, uygulamanın her yerinden
    /// açılabilmesi gerektiği için kökte duruyor.
    @State private var isLoggingCraving = false

    /// Günün sözü. `RootView` sahibi, environment üzerinden dağıtılıyor —
    /// `AppRouter` ile aynı desen.
    @State private var motivation = MotivationStore()
    @State private var airQuality = AirQualityStore()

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
        .modifier(TabBarChrome(isLoggingCraving: $isLoggingCraving))
        .sheet(isPresented: $isLoggingCraving) {
            CravingLoggerView()
        }
        .environment(router)
        .environment(motivation)
        .environment(airQuality)
    }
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
    @Binding var isLoggingCraving: Bool

    func body(content: Content) -> some View {
        if #available(iOS 26.1, *) {
            content
                // Aşağı kaydırınca sekme çubuğu küçülüp içeriğe yer açar.
                .tabBarMinimizeBehavior(.onScrollDown)
                // `isEnabled:` accessory'yi tamamen kaldırıyor. Modifier hep uygulandığı
                // için `TabView`'ın kimliği bozulmuyor — koşulu dışarı alsaydık
                // `_ConditionalContent` üretir, her geçişte sekmeler sıfırlanırdı.
                .tabViewBottomAccessory(isEnabled: router.isAtRoot) {
                    CravingButton { isLoggingCraving = true }
                }
        } else if #available(iOS 26.0, *) {
            // 26.0'da `isEnabled:` aşırı yüklemesi yok; accessory her ekranda görünür.
            content
                .tabBarMinimizeBehavior(.onScrollDown)
                .tabViewBottomAccessory {
                    CravingButton { isLoggingCraving = true }
                }
        } else {
            // iOS 18–25: bottom accessory yok. Kendi yüzen butonumuzu güvenli alana
            // ekliyoruz — `safeAreaInset` içeriğin altını da otomatik olarak açıyor,
            // yani liste kaydırınca butonun altında kalmıyor.
            content
                .safeAreaInset(edge: .bottom, spacing: 0) {
                    if router.isAtRoot {
                        CravingButton(showsBackground: true) { isLoggingCraving = true }
                            .padding(.horizontal, 20)
                            .padding(.bottom, 8)
                    }
                }
        }
    }
}

#Preview {
    RootView()
}
