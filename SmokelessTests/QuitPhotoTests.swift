//
//  QuitPhotoTests.swift
//  SmokelessTests
//

import Testing
import Foundation
import CoreGraphics
import ImageIO
import UniformTypeIdentifiers
import SwiftData
@testable import Smokeless

/// Bugün kartındaki fotoğraf akışı, ekran olmadan: kartın yaptığı üç adım
/// (`PhotoProcessor.prepare` → `attempt.photo = …` → kaydet) ve kaldırma.
///
/// Diskte bir dosyayla çalışıyor, çünkü `.externalStorage`'ın ayrı dosyası ancak
/// orada görünüyor. Görüntü gürültülü: düz renkli bir JPEG birkaç KB tutar ve
/// SwiftData onu satırın içine yazar, ayrı dosya hiç oluşmaz.
@Suite("Bırakma günü fotoğrafı")
struct QuitPhotoTests {

    // MARK: - Yardımcılar

    /// Her test için boş bir klasör ve içinde açılacak dosyanın adresi.
    private func makeStoreURL() throws -> URL {
        let folder = URL.temporaryDirectory
            .appending(path: "QuitPhotoTests-\(UUID().uuidString)", directoryHint: .isDirectory)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        return folder.appending(path: "default.store")
    }

    /// SwiftData'nın büyük verileri yazdığı klasördeki dosyalar.
    private func externalFiles(nextTo storeURL: URL) -> [String] {
        let folder = storeURL.deletingLastPathComponent()
            .appending(path: ".default_SUPPORT/_EXTERNAL_DATA", directoryHint: .isDirectory)
        return (try? FileManager.default.contentsOfDirectory(atPath: folder.path())) ?? []
    }

    /// Kameradan ya da galeriden gelmiş gibi büyük, gürültülü, GPS'li bir JPEG.
    private func makeCameraLikeJPEG(width: Int = 2400, height: Int = 1800) throws -> Data {
        let bytesPerRow = width * 4
        var pixels = [UInt8](repeating: 0, count: bytesPerRow * height)
        // Tek çağrıda rastgele baytlar; dördüncü bayt `noneSkipLast` ile yok sayılıyor.
        pixels.withUnsafeMutableBytes { arc4random_buf($0.baseAddress, $0.count) }
        let image = try pixels.withUnsafeMutableBytes { buffer in
            let context = try #require(CGContext(
                data: buffer.baseAddress, width: width, height: height,
                bitsPerComponent: 8, bytesPerRow: bytesPerRow,
                space: CGColorSpaceCreateDeviceRGB(),
                bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue
            ))
            return try #require(context.makeImage())
        }

        let output = NSMutableData()
        let destination = try #require(CGImageDestinationCreateWithData(
            output, UTType.jpeg.identifier as CFString, 1, nil
        ))
        let properties: [CFString: Any] = [
            kCGImagePropertyGPSDictionary: [
                kCGImagePropertyGPSLatitude: 38.42,
                kCGImagePropertyGPSLatitudeRef: "N",
                kCGImagePropertyGPSLongitude: 27.14,
                kCGImagePropertyGPSLongitudeRef: "E",
            ],
        ]
        CGImageDestinationAddImage(destination, image, properties as CFDictionary)
        #expect(CGImageDestinationFinalize(destination))
        return output as Data
    }

    // MARK: - Testler

    @Test("Hazırlanan fotoğraf denemeye kaydediliyor, dosya yeniden açılınca küçültülmüş ve GPS'siz geliyor")
    func preparedPhotoIsStored() async throws {
        let url = try makeStoreURL()
        defer { try? FileManager.default.removeItem(at: url.deletingLastPathComponent()) }
        let input = try makeCameraLikeJPEG()

        // Kartın `save(_:)` fonksiyonunun yaptığı: hazırla, denemeye yaz.
        // Uygulamada kaydetmeyi autosave yapıyor; burada elle.
        do {
            let container = try ModelContainer.smokeless(configuration: ModelConfiguration(url: url))
            let context = ModelContext(container)
            let attempt = QuitAttempt(note: "fotoğraflı")
            context.insert(attempt)
            attempt.photo = try await PhotoProcessor.prepare(input)
            try context.save()
        }
        #expect(externalFiles(nextTo: url).count == 1)

        let container = try ModelContainer.smokeless(configuration: ModelConfiguration(url: url))
        let attempt = try #require(try ModelContext(container).fetch(FetchDescriptor<QuitAttempt>()).first)
        let photo = try #require(attempt.photo)
        #expect(photo.count < input.count)

        let source = try #require(CGImageSourceCreateWithData(photo as CFData, nil))
        #expect(CGImageSourceGetType(source) as String? == UTType.jpeg.identifier)
        let properties = try #require(CGImageSourceCopyPropertiesAtIndex(source, 0, nil) as? [CFString: Any])
        #expect(properties[kCGImagePropertyPixelWidth] as? Int == 1600)
        #expect(properties[kCGImagePropertyPixelHeight] as? Int == 1200)
        #expect(properties[kCGImagePropertyGPSDictionary] == nil)
    }

    @Test("Fotoğraf kaldırılınca alan boşalıyor ve ayrı dosya da siliniyor")
    func removingPhotoDeletesExternalFile() async throws {
        let url = try makeStoreURL()
        defer { try? FileManager.default.removeItem(at: url.deletingLastPathComponent()) }

        let container = try ModelContainer.smokeless(configuration: ModelConfiguration(url: url))
        let context = ModelContext(container)
        let attempt = QuitAttempt(note: "fotoğraflı")
        context.insert(attempt)
        attempt.photo = try await PhotoProcessor.prepare(try makeCameraLikeJPEG())
        try context.save()
        #expect(externalFiles(nextTo: url).count == 1)

        // Onay penceresindeki "Kaldır" düğmesinin yaptığı.
        attempt.photo = nil
        try context.save()

        #expect(externalFiles(nextTo: url).isEmpty)
        let reopened = try ModelContainer.smokeless(configuration: ModelConfiguration(url: url))
        let stored = try ModelContext(reopened).fetch(FetchDescriptor<QuitAttempt>())
        #expect(stored.map(\.note) == ["fotoğraflı"])
        #expect(stored.first?.photo == nil)
    }

    @Test("Görüntü olmayan veri denemeye hiçbir şey yazmıyor")
    func unreadableDataLeavesAttemptUntouched() async throws {
        let container = try ModelContainer.smokeless(
            configuration: ModelConfiguration(isStoredInMemoryOnly: true)
        )
        let context = ModelContext(container)
        let attempt = QuitAttempt(note: "boş")
        context.insert(attempt)

        // Kart hatayı yakalayıp uyarı gösteriyor; deneme olduğu gibi kalmalı.
        await #expect(throws: PhotoProcessor.Failure.unreadable) {
            attempt.photo = try await PhotoProcessor.prepare(Data("fotoğraf değil".utf8))
        }
        #expect(attempt.photo == nil)
    }
}
