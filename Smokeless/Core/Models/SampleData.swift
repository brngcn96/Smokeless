//
//  SampleData.swift
//  Smokeless
//

import Foundation
import SwiftData

/// Preview'lar için bellekte yaşayan, örnek verilerle dolu bir container.
///
/// `isStoredInMemoryOnly: true` — diske hiçbir şey yazılmıyor, preview kapanınca
/// veri kayboluyor. Preview'ların gerçek veritabanını kirletmemesi için şart.
@MainActor
enum SampleData {

    static let container: ModelContainer = {
        let configuration = ModelConfiguration(isStoredInMemoryOnly: true)
        guard let container = try? ModelContainer(
            for: CravingLog.self,
            QuitAttempt.self,
            configurations: configuration
        ) else {
            fatalError("Örnek container kurulamadı")
        }

        let context = container.mainContext

        let attempt = QuitAttempt(startDate: .now.addingTimeInterval(-12 * 86_400))
        context.insert(attempt)

        for log in logs {
            log.attempt = attempt      // ters ilişki otomatik dolar
            context.insert(log)
        }
        return container
    }()

    static var logs: [CravingLog] {
        [
            CravingLog(date: .now.addingTimeInterval(-3_600), intensity: 7, trigger: .coffee, resisted: true),
            CravingLog(date: .now.addingTimeInterval(-28_000), intensity: 9, trigger: .stress, resisted: false, note: "Toplantı sonrası"),
            CravingLog(date: .now.addingTimeInterval(-90_000), intensity: 5, trigger: .meal, resisted: true),
            CravingLog(date: .now.addingTimeInterval(-160_000), intensity: 8, trigger: .social, resisted: true),
            CravingLog(date: .now.addingTimeInterval(-250_000), intensity: 4, trigger: .boredom, resisted: true)
        ]
    }
}
