//
//  CravingStore.swift
//  Smokeless
//

import Foundation
import SwiftData

/// Arka planda toplu veri işi yapan aktör.
///
/// Neden gerekli: `@Query` ve `modelContext` ana thread'de çalışıyor. 500 kayıt
/// eklemek ya da hepsini silmek gibi işler ana thread'i kilitler, arayüz donar.
///
/// `@ModelActor` makrosu bu sınıfa şunları ekliyor:
///   • `nonisolated let modelContainer: ModelContainer`
///   • `nonisolated let modelExecutor: any ModelExecutor`
///   • `var modelContext: ModelContext` — **aktöre ait, kendi** context'i
///   • `init(modelContainer:)`
///
/// Kritik nokta: context dışarıdan verilmiyor, aktörün **içinde** yaratılıyor.
/// Sebebi `ModelContext`'in `Sendable` olmaması — izolasyon sınırından geçemez.
/// `ModelContainer` ise `Sendable`, o yüzden onu içeri geçirebiliyoruz.
@ModelActor
actor CravingStore {

    /// Toplu örnek veri üretir.
    func seedDemoData(count: Int) throws {
        let attempt = QuitAttempt.activeOrNew(in: modelContext)

        for offset in 0..<count {
            let log = CravingLog(
                date: .now.addingTimeInterval(-Double(offset) * 3_600),
                intensity: Int.random(in: 1...10),
                trigger: CravingTrigger.allCases.randomElement() ?? .other,
                resisted: Bool.random()
            )
            log.attempt = attempt
            modelContext.insert(log)
        }

        try modelContext.save()
    }

    /// Tüm istek kayıtlarını siler.
    ///
    /// **Neden `modelContext.delete(model: CravingLog.self)` kullanmıyoruz:**
    /// o toplu silme (batch delete) doğrudan SQL seviyesinde çalışıyor, nesne
    /// grafiğini atlıyor. `CravingLog.attempt` bir ters ilişki taşıdığı için
    /// SwiftData karşı tarafı güncelleyemiyor ve şu hatayı veriyor:
    ///
    ///     Batch delete failed due to mandatory nullify inverse on CravingLog/attempt
    ///
    /// İlişkisi olan modellerde tek tek silmek gerekiyor — SwiftData böylece her
    /// silmede ters ilişkiyi temizleyebiliyor. Karşılığında biraz daha yavaş.
    func deleteAllCravings() throws {
        let logs = try modelContext.fetch(FetchDescriptor<CravingLog>())
        for log in logs {
            modelContext.delete(log)
        }
        try modelContext.save()
    }

    /// Belirli bir tarihten sonraki kayıtların özetini çıkarır.
    ///
    /// Dönüş tipi neden `CravingLog` dizisi değil: modeller `Sendable` değil, aktörün
    /// dışına çıkamazlar. Sınırdan sadece `Sendable` bir özet geçebilir.
    func summary(since: Date) throws -> CravingSummary {
        let descriptor = FetchDescriptor<CravingLog>(
            predicate: #Predicate { $0.date >= since }
        )
        let logs = try modelContext.fetch(descriptor)

        return CravingSummary(
            total: logs.count,
            resisted: logs.count(where: \.resisted),
            averageIntensity: logs.isEmpty
                ? 0
                : Double(logs.reduce(0) { $0 + $1.intensity }) / Double(logs.count)
        )
    }
}

/// Aktör sınırından geçebilen özet.
///
/// **`nonisolated` neden şart:** projede `SWIFT_DEFAULT_ACTOR_ISOLATION = MainActor`
/// açık, yani yazdığın her tip varsayılan olarak `@MainActor`. Bu struct'ı sadece
/// `Sendable` yapmak yetmiyordu — aktörden dönüyordu ama property'leri ana thread
/// dışından okunamıyordu:
///
///     error: main actor-isolated property 'total' cannot be accessed
///            from outside of the actor
///
/// `nonisolated` bu tipi varsayılan izolasyondan muaf tutuyor: hiçbir aktöre ait değil,
/// her yerden okunabilir. Değişmez (immutable) ve `Sendable` olduğu için de güvenli.
nonisolated struct CravingSummary: Sendable, Equatable {
    let total: Int
    let resisted: Int
    let averageIntensity: Double

    var resistanceRate: Double {
        total == 0 ? 0 : Double(resisted) / Double(total)
    }
}
