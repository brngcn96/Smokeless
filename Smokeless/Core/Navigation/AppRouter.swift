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

/// Uygulamanın navigasyon durumu: hangi sekme seçili ve her sekmenin yığınında ne var.
///
/// `@Observable` sayesinde izleme keyPath bazında: yalnızca `journalPath`'i okuyan bir
/// view, `todayPath` değiştiğinde yeniden çizilmiyor.
@Observable
final class AppRouter {

    var selectedTab: AppTab = .today

    var todayPath: [TodayRoute] = []
    var journalPath: [JournalRoute] = []
    var insightsPath: [InsightsRoute] = []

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
    /// Faz 7'de bildirim/widget'tan gelen deep link'ler tam olarak buradan geçecek.
    func show(_ route: TodayRoute) {
        selectedTab = .today
        todayPath.append(route)
    }

    func show(_ route: JournalRoute) {
        selectedTab = .journal
        journalPath.append(route)
    }
    
    func show (_ route: InsightsRoute) {
        selectedTab = .insights
        insightsPath.append(route)
    }
}
