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

    /// Veritabanı. Görünüm ağacı kurulmadan önce, uygulama başlarken bir kez açılıyor.
    private let container: ModelContainer

    init() {
        do {
            container = try .smokeless()
        } catch {
            // Dosya açılamadıysa (göç başarısız, disk dolu) burada durmak, boş bir
            // veritabanıyla devam edip kullanıcıya verisi silinmiş gibi göstermekten
            // iyi. Hata mesajı çökme raporunda kalıyor.
            fatalError("Veritabanı açılamadı: \(error)")
        }
        // Eski sürümden güncelleyen kullanıcı tanıtımı görmesin. View'lar kurulmadan
        // önce: Bugün ekranı ilk açılışta deneme oluşturuyor, sonra yapılan kontrol
        // yeni kullanıcıyı da "verisi var" sayardı.
        OnboardingGate.markExistingUser(in: container.mainContext)
    }

    var body: some Scene {
        WindowGroup {
            RootView()
        }
        // Veritabanını `\.modelContext` environment değeri olarak tüm view ağacına
        // dağıtır. `@Query` ve `@Environment(\.modelContext)` bunu kullanıyor.
        //
        // Faz 9'a kadar burada `.modelContainer(for: [CravingLog.self, QuitAttempt.self])`
        // vardı: şemayı tip listesinden çıkarıyordu ve sürüm bilgisi yoktu. Artık şema
        // ve göç planı `ModelContainer.smokeless()` içinde.
        .modelContainer(container)
    }
}
