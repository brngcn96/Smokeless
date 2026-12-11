//
//  AppRouter.swift
//  Smokeless
//

import SwiftUI
import SwiftData

// MARK: - Sekmeler

/// Uygulamanın ana sekmeleri.
///
/// Sekmeyi bir `enum` ile temsil etmek, `UITabBarController`'daki "index 2 neydi?"
/// probleminden kurtarıyor: seçim tip güvenli hâle geliyor.
enum AppTab: Hashable, CaseIterable, Identifiable {
    case today
    case journal
    case insights

    var id: Self { self }

    var title: LocalizedStringKey {
        switch self {
        case .today: "Bugün"
        case .journal: "Günlük"
        case .insights: "İstatistik"
        }
    }

    var systemImage: String {
        switch self {
        case .today: "lungs.fill"
        case .journal: "book.pages.fill"
        case .insights: "chart.xyaxis.line"
        }
    }
}

// MARK: - Rotalar

// Her sekmenin kendi rota tipi var. Rotalar `Hashable` olmak zorunda — çünkü
// `NavigationStack` yolu (path) bir dizi hashable değerden oluşuyor ve SwiftUI
// bu değerlerle hangi ekranın açılacağına karar veriyor.
//
// UIKit karşılığı: `navigationController.pushViewController(vc, animated: true)`
// yerine "yola bir değer ekle, SwiftUI karşılık gelen view'ı kendisi kursun."

enum TodayRoute: Hashable {
    case allMilestones
    case airQuality
}

enum JournalRoute: Hashable {
    /// `PersistentIdentifier` SwiftData'nın kalıcı kimliği — `UUID` yerine bunu
    /// taşıyoruz ki kaydı veritabanından geri bulabilelim. `Hashable` olduğu için
    /// doğrudan `NavigationStack` yoluna konabiliyor.
    case entry(id: PersistentIdentifier)
}

enum InsightsRoute: Hashable {
    case settings
}

// MARK: - Router

/// Uygulamanın navigasyon durumu: hangi sekme seçili, her sekmenin yığınında ne var
/// ve global "istek geldi" sayfası açık mı.
///
/// `@Observable` sayesinde izleme keyPath bazında: yalnızca `journalPath`'i okuyan bir
/// view, `todayPath` değiştiğinde yeniden çizilmiyor.
@Observable
final class AppRouter {

    var selectedTab: AppTab = .today

    var todayPath: [TodayRoute] = []
    var journalPath: [JournalRoute] = []
    var insightsPath: [InsightsRoute] = []

    /// "İstek geldi" sayfası. Eskiden `RootView`'da `@State`'ti; bir bildirimden
    /// açılabilmesi gerekince router'a taşındı. Kural: kodla sürülmesi gereken
    /// navigasyon durumu view'da değil, router'da yaşar.
    var isLoggingCraving = false

    /// İsli Pofi'nin penceresi (Faz 11 Parça 5). Bugün'deki yüzen buton açıyor, `RootView`
    /// sekmelerin üstünde gösteriyor; ikisi ayrı view'larda olduğu için durum burada.
    var isShowingRecovery = false

    /// Seçili sekmenin kök ekranında mıyız?
    var isAtRoot: Bool {
        switch selectedTab {
        case .today: todayPath.isEmpty
        case .journal: journalPath.isEmpty
        case .insights: insightsPath.isEmpty
        }
    }

    /// Bir sekmenin yığınını köke döndürür.
    func popToRoot(_ tab: AppTab) {
        switch tab {
        case .today: todayPath.removeAll()
        case .journal: journalPath.removeAll()
        case .insights: insightsPath.removeAll()
        }
    }

    /// Sekmeyi değiştirip o sekmede bir ekrana gider.
    func show(_ route: TodayRoute) {
        selectedTab = .today
        todayPath.append(route)
    }

    func show(_ route: JournalRoute) {
        selectedTab = .journal
        journalPath.append(route)
    }

    func show(_ route: InsightsRoute) {
        selectedTab = .insights
        insightsPath.append(route)
    }

    /// Uygulamanın dışından gelen bir bağlantıyı açar: bildirim, widget, adres.
    ///
    /// Kullanıcı o anda uygulamanın herhangi bir yerinde olabilir. Bu yüzden önce
    /// açık sayfa kapanıyor (yoksa yeni ekran sayfanın altında kalırdı) ve hedef
    /// sekmenin yığını köke dönüyor (yoksa aynı ekran üst üste ikinci kez açılırdı).
    func open(_ link: DeepLink) {
        isLoggingCraving = false
        isShowingRecovery = false

        switch link {
        case .milestones:
            // Kilometre taşı bildirimi Bugün'ün köküne açılıyor: kutlanmayı bekleyen
            // taş varsa kutlama kartı en üstte duruyor (Faz 10 Parça 8). Eskiden
            // tüm taşların listesine gidiyordu; liste "Tümü"den hâlâ bir dokunuş uzakta.
            popToRoot(.today)
            selectedTab = .today
        case .recovery:
            // Kilometre taşı bildirimi (Faz 11 Parça 6): "Pofi biraz daha iyileşti"
            // diyen bildirime dokunan kullanıcı Pofi'yi görmeli. Pencere Bugün'ün
            // kökünün üstünde açılıyor; kapatınca kutlama kartı altta bekliyor.
            popToRoot(.today)
            selectedTab = .today
            isShowingRecovery = true
        case .airQuality:
            popToRoot(.today)
            show(TodayRoute.airQuality)
        case .logCraving:
            isLoggingCraving = true
        case .journal:
            popToRoot(.journal)
            selectedTab = .journal
        }
    }
}
