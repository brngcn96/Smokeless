//
//  QuitAttempt.swift
//  Smokeless
//

import Foundation
import SwiftData

/// Bir bırakma denemesi.
///
/// Neden `@AppStorage`'daki tek bir tarih yerine bu model: bırakmak tek seferlik bir
/// olay değil. Kullanıcı birkaç kez deneyebilir, ve "üçüncü denemende 4 ay dayandın"
/// bilgisi motive edici. Tek bir `Date` bu geçmişi taşıyamaz.
///
/// `endDate == nil` → deneme hâlâ sürüyor.
@Model
final class QuitAttempt {

    var startDate: Date

    /// `nil` ise deneme devam ediyor demek.
    var endDate: Date?

    var note: String

    /// Bu deneme sırasında yaşanan istekler.
    ///
    /// İlişkinin **çoklu ucu** burası. `@Relationship` bu property'ye takılıyor çünkü
    /// ilişki olan alan bu — başka bir modele (`CravingLog`) işaret ediyor.
    ///
    /// • `inverse: \CravingLog.attempt` → "bu ilişkinin öbür yüzü `CravingLog.attempt`."
    ///   Bunu yazmazsan SwiftData iki ayrı bağımsız ilişki sanır ve iki taraf birbirinden
    ///   habersiz kalır.
    ///
    /// • `deleteRule: .cascade` → deneme silinirse istekleri de silinsin. Alternatifi
    ///   `.nullify` olurdu: kayıtlar kalır, sadece `attempt` alanları `nil` olur.
    @Relationship(deleteRule: .cascade, inverse: \CravingLog.attempt)
    var cravings: [CravingLog] = []

    init(startDate: Date = .now, endDate: Date? = nil, note: String = "") {
        self.startDate = startDate
        self.endDate = endDate
        self.note = note
    }

    /// Denemenin şu ana kadarki (veya bittiyse toplam) süresi.
    var duration: TimeInterval {
        (endDate ?? .now).timeIntervalSince(startDate)
    }

    var isActive: Bool { endDate == nil }

    /// Bu denemede direnilen istek oranı. İlişki sayesinde tek satır.
    var resistanceRate: Double {
        guard !cravings.isEmpty else { return 0 }
        return Double(cravings.count(where: \.resisted)) / Double(cravings.count)
    }
}

// MARK: - Sorgulama

extension QuitAttempt {
    /// Süren denemeyi bulur, yoksa yeni bir tane açar.
    ///
    /// `FetchDescriptor` view dışından, **emir kipiyle** sorgulamanın yolu. `@Query`
    /// bir view'a bağlı ve otomatik güncelleniyordu; bu ise tek seferlik bir soru:
    /// "şu an aktif deneme hangisi?"
    static func activeOrNew(in context: ModelContext) -> QuitAttempt {
        var descriptor = FetchDescriptor<QuitAttempt>(
            // `#Predicate` yazdığın Swift ifadesini veritabanı sorgusuna çeviren makro.
            // Filtreleme bellekte değil SQLite tarafında oluyor.
            predicate: #Predicate { $0.endDate == nil },
            sortBy: [SortDescriptor(\.startDate, order: .reverse)]
        )
        descriptor.fetchLimit = 1

        if let existing = try? context.fetch(descriptor).first {
            return existing
        }

        let created = QuitAttempt()
        context.insert(created)
        return created
    }
}
