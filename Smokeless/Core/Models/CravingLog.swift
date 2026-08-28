//
//  CravingLog.swift
//  Smokeless
//

import Foundation
import SwiftData

/// Bir sigara isteği kaydı.
///
/// `@Model` makrosu bu sınıfa şunları ekliyor (Xcode'da sağ tık → Expand Macro ile
/// görebilirsin):
///   • `PersistentModel` uyumu — kalıcılık altyapısına bağlanıyor
///   • Her property'nin arkasına veritabanı erişimi — tıpkı `@Observable`'daki gibi
///     `get`/`set` sarmalanıyor, ama değer bellekte değil diskte
///   • `Observable` uyumu — yani `@Query` ile gelen nesneler view'ları kendiliğinden
///     güncelliyor, ayrıca bir şey yapman gerekmiyor
///
/// `final` zorunlu: SwiftData alt sınıflara izin vermiyor.
@Model
final class CravingLog {

    /// Kaydın zamanı. Sıralama ve gruplama bunun üzerinden yapılıyor.
    var date: Date

    /// 1–10 arası istek şiddeti.
    var intensity: Int

    /// Tetikleyici. `Codable` enum olduğu için SwiftData doğrudan saklıyor.
    var trigger: CravingTrigger

    /// Kullanıcı direndi mi, yoksa içti mi?
    var resisted: Bool

    /// Serbest not. Boş olabilir.
    var note: String

    /// Bu isteğin ait olduğu bırakma denemesi.
    ///
    /// İlişkinin **tekil ucu**. Burada `@Relationship` yok — `inverse:` yalnızca bir
    /// tarafa yazılır, karşı taraf onu görüp kendini bağlıyor.
    ///
    /// Optional olmak zorunda: bir kayıt henüz hiçbir denemeye bağlanmamış olabilir
    /// (ya da bağlı olduğu deneme `.nullify` ile silinmiş olabilir).
    var attempt: QuitAttempt?

    init(
        date: Date = .now,
        intensity: Int,
        trigger: CravingTrigger,
        resisted: Bool,
        note: String = "",
        attempt: QuitAttempt? = nil
    ) {
        self.date = date
        self.intensity = intensity
        self.trigger = trigger
        self.resisted = resisted
        self.note = note
        self.attempt = attempt
    }
}
