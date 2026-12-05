//
//  SmokelessApp.swift
//  Smokeless
//

import SwiftUI
import SwiftData

/// Uygulamanın giriş noktası.
///
/// UIKit karşılığı: `AppDelegate` + `SceneDelegate` + `window.rootViewController = ...`
/// SwiftUI'da bunların yerine `App` protokolüne uyan bir `struct` var. Sahne (scene)
/// yönetimini `WindowGroup` yapıyor; bize sadece kök view'ı tarif etmek kalıyor.
@main
struct SmokelessApp: App {

    /// UIKit'in `AppDelegate`'i. SwiftUI örneği kendisi kuruyor ve UIKit'e veriyor;
    /// `@Observable` olduğu için environment'a da koyuyor.
    @UIApplicationDelegateAdaptor private var appDelegate: AppDelegate

    var body: some Scene {
        WindowGroup {
            RootView()
        }
        // Veritabanını kurar ve `\.modelContext` environment değeri olarak tüm
        // view ağacına dağıtır. `@Query` ve `@Environment(\.modelContext)` bunu
        // kullanıyor — yani environment mekanizmasının bir örneği daha.
        //
        // Şema burada listelenen tiplerden çıkarılıyor; ayrı bir model dosyası yok.
        .modelContainer(for: [CravingLog.self, QuitAttempt.self])
    }
}
