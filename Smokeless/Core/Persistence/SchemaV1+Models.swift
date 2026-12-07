//
//  SchemaV1+Models.swift
//  Smokeless
//
//  Created by Baran Göcen on 6.12.2026.
//

import Foundation
import SwiftData

/// 1. sürümün donmuş modelleri: Faz 1–8'de veritabanına yazılan sınıfların birebir
/// kopyası.
///
/// Neden kopya: göç planı eski dosyayı tanımak için 1. sürümün yapısını bilmek
/// zorunda. Canlı `QuitAttempt` artık fotoğraflı (2. sürüm), o yüzden 1. sürümü
/// anlatamaz. SwiftData dosyanın sürümünü alanlardan, tiplerinden ve ilişkilerden
/// hesapladığı bir özetle buluyor; bu kopyada tek bir alan farklı olursa özet tutmaz
/// ve eski dosya "bilinmeyen sürüm" diye açılmaz.
///
/// **Bu dosyaya dokunulmaz.** Davranış (hesaplanan property'ler, sorgular) yok,
/// yalnızca saklanan alanlar var: göç sırasında bunlar okunuyor, ekranda kullanılmıyor.
///
/// Varlık (entity) adı sınıfın kendi adı: `SchemaV1.QuitAttempt` da veritabanında
/// "QuitAttempt" diye geçiyor, canlı sınıfla aynı tabloyu anlatıyor.
extension SchemaV1 {

    @Model
    final class QuitAttempt {
        var startDate: Date
        var endDate: Date?
        var note: String

        @Relationship(deleteRule: .cascade, inverse: \SchemaV1.CravingLog.attempt)
        var cravings: [SchemaV1.CravingLog] = []

        init(startDate: Date, endDate: Date? = nil, note: String = "") {
            self.startDate = startDate
            self.endDate = endDate
            self.note = note
        }
    }

    @Model
    final class CravingLog {
        var date: Date
        var intensity: Int
        var trigger: CravingTrigger
        var resisted: Bool
        var note: String
        var attempt: SchemaV1.QuitAttempt?

        init(
            date: Date,
            intensity: Int,
            trigger: CravingTrigger,
            resisted: Bool,
            note: String = "",
            attempt: SchemaV1.QuitAttempt? = nil
        ) {
            self.date = date
            self.intensity = intensity
            self.trigger = trigger
            self.resisted = resisted
            self.note = note
            self.attempt = attempt
        }
    }
}
