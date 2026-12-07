//
//  SchemaTests.swift
//  SmokelessTests
//

import Testing
import Foundation
import SwiftData
@testable import Smokeless

/// Veritabanı dosyasının sürümler arasında taşınması.
///
/// Bellekteki container yetmiyor: göç diskteki bir dosyada oluyor. Her test kendi
/// geçici klasöründe bir dosya açıyor, container'ı bırakıp aynı dosyayı yeniden açıyor.
@Suite("Şema ve göç")
struct SchemaTests {

    /// Her test için boş bir klasör ve içinde açılacak dosyanın adresi.
    private func makeStoreURL() throws -> URL {
        let folder = URL.temporaryDirectory
            .appending(path: "SchemaTests-\(UUID().uuidString)", directoryHint: .isDirectory)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        return folder.appending(path: "default.store")
    }

    @Test("Planın son sürümü uygulamanın kullandığı sürüm")
    func latestSchemaIsLast() {
        let ids = SmokelessMigrationPlan.schemas.map(ObjectIdentifier.init)
        #expect(ids == [ObjectIdentifier(SchemaV1.self), ObjectIdentifier(SchemaV2.self)])
        #expect(SchemaV2.versionIdentifier == Schema.Version(2, 0, 0))
        #expect(SmokelessMigrationPlan.stages.count == SmokelessMigrationPlan.schemas.count - 1)
    }

    @Test("Faz 1–8'in dosyası 2. sürüme taşınıyor, veri yerinde, fotoğraf boş")
    func v1StoreMigratesToV2() throws {
        let url = try makeStoreURL()
        defer { try? FileManager.default.removeItem(at: url.deletingLastPathComponent()) }
        let quitDate = Date(timeIntervalSince1970: 1_700_000_000)

        // Faz 1–8 böyle açıyordu: tip listesi, sürüm ve plan yok. Tipler artık
        // 1. sürümün donmuş kopyaları.
        do {
            let container = try ModelContainer(
                for: SchemaV1.CravingLog.self, SchemaV1.QuitAttempt.self,
                configurations: ModelConfiguration(url: url)
            )
            let context = ModelContext(container)
            let attempt = SchemaV1.QuitAttempt(startDate: quitDate, note: "ilk")
            context.insert(attempt)
            context.insert(SchemaV1.CravingLog(
                date: quitDate.addingTimeInterval(3_600),
                intensity: 6, trigger: .coffee, resisted: true, attempt: attempt
            ))
            try context.save()
        }

        // Faz 9'dan itibaren böyle açılıyor: plan dosyayı 1. sürüm diye tanıyıp taşıyor.
        let container = try ModelContainer.smokeless(configuration: ModelConfiguration(url: url))
        let context = ModelContext(container)

        let attempts = try context.fetch(FetchDescriptor<QuitAttempt>())
        #expect(attempts.count == 1)
        #expect(attempts.first?.startDate == quitDate)
        #expect(attempts.first?.note == "ilk")
        #expect(attempts.first?.photo == nil)
        #expect(attempts.first?.cravings.count == 1)
        #expect(attempts.first?.cravings.first?.trigger == .coffee)
    }

    @Test("Fotoğraf kaydedilip dosya yeniden açılınca aynı baytlar geliyor")
    func photoRoundTrip() throws {
        let url = try makeStoreURL()
        defer { try? FileManager.default.removeItem(at: url.deletingLastPathComponent()) }
        // `.externalStorage`'ın ayrı dosyaya yazdığı boyutta bir veri (birkaç yüz KB).
        let photo = Data((0..<300_000).map { UInt8(truncatingIfNeeded: $0) })

        do {
            let container = try ModelContainer.smokeless(configuration: ModelConfiguration(url: url))
            let context = ModelContext(container)
            let attempt = QuitAttempt(note: "fotoğraflı")
            attempt.photo = photo
            context.insert(attempt)
            try context.save()
        }

        let container = try ModelContainer.smokeless(configuration: ModelConfiguration(url: url))
        let attempts = try ModelContext(container).fetch(FetchDescriptor<QuitAttempt>())
        #expect(attempts.map(\.note) == ["fotoğraflı"])
        #expect(attempts.first?.photo == photo)
    }
}
