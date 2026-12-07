//
//  PhotoProcessorTests 2.swift
//  Smokeless
//
//  Created by Baran Göcen on 7.12.2026.
//

import Testing
import Foundation
import CoreGraphics
import ImageIO
import UniformTypeIdentifiers
@testable import Smokeless

/// Fotoğraf hazırlama. Test görüntüleri kodla üretiliyor: bir renk, istenen boyut,
/// istenirse EXIF yönü ve GPS bilgisi.
@Suite("Fotoğraf hazırlama")
struct PhotoProcessorTests {

    // MARK: - Yardımcılar

    /// `width × height` piksellik düz renkli bir görüntüyü JPEG verisi olarak üretir.
    private func makeImageData(
        width: Int,
        height: Int,
        orientation: Int? = nil,
        withGPS: Bool = false
    ) throws -> Data {
        let context = try #require(CGContext(
            data: nil, width: width, height: height,
            bitsPerComponent: 8, bytesPerRow: 0,
            space: CGColorSpaceCreateDeviceRGB(),
            bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue
        ))
        context.setFillColor(red: 0.2, green: 0.6, blue: 0.9, alpha: 1)
        context.fill(CGRect(x: 0, y: 0, width: width, height: height))
        let image = try #require(context.makeImage())

        var properties: [CFString: Any] = [:]
        if let orientation {
            properties[kCGImagePropertyOrientation] = orientation
        }
        if withGPS {
            properties[kCGImagePropertyGPSDictionary] = [
                kCGImagePropertyGPSLatitude: 38.42,
                kCGImagePropertyGPSLatitudeRef: "N",
                kCGImagePropertyGPSLongitude: 27.14,
                kCGImagePropertyGPSLongitudeRef: "E",
            ]
        }

        let output = NSMutableData()
        let destination = try #require(CGImageDestinationCreateWithData(
            output, UTType.jpeg.identifier as CFString, 1, nil
        ))
        CGImageDestinationAddImage(destination, image, properties as CFDictionary)
        #expect(CGImageDestinationFinalize(destination))
        return output as Data
    }

    /// Bir görüntü verisinin türü, piksel boyutu ve özellikleri.
    private func inspect(_ data: Data) throws -> (type: String, width: Int, height: Int, properties: [CFString: Any]) {
        let source = try #require(CGImageSourceCreateWithData(data as CFData, nil))
        let type = try #require(CGImageSourceGetType(source)) as String
        let properties = try #require(
            CGImageSourceCopyPropertiesAtIndex(source, 0, nil) as? [CFString: Any]
        )
        let width = try #require(properties[kCGImagePropertyPixelWidth] as? Int)
        let height = try #require(properties[kCGImagePropertyPixelHeight] as? Int)
        return (type, width, height, properties)
    }

    // MARK: - Testler

    @Test("Büyük fotoğraf uzun kenarı 1600 olacak şekilde küçülüyor, oran korunuyor")
    func largeImageIsDownscaled() throws {
        let input = try makeImageData(width: 4000, height: 3000)
        let output = try PhotoProcessor.process(input)
        let info = try inspect(output)

        #expect(info.type == UTType.jpeg.identifier)
        #expect(info.width == 1600)
        #expect(info.height == 1200)
    }

    @Test("Küçük fotoğraf büyütülmüyor")
    func smallImageIsNotUpscaled() throws {
        let output = try PhotoProcessor.process(try makeImageData(width: 800, height: 600))
        let info = try inspect(output)
        #expect(info.width == 800)
        #expect(info.height == 600)
    }

    @Test("EXIF yönü piksellere uygulanıyor, yön notu çıktıda kalmıyor")
    func orientationIsApplied() throws {
        // 6 = "90° saat yönünde çevirerek göster": dik çekilmiş telefon fotoğrafı.
        let input = try makeImageData(width: 400, height: 200, orientation: 6)
        let info = try inspect(try PhotoProcessor.process(input))

        #expect(info.width == 200)
        #expect(info.height == 400)
        let orientation = info.properties[kCGImagePropertyOrientation] as? Int
        #expect(orientation == nil || orientation == 1)
    }

    @Test("Konum bilgisi (GPS) çıktıya taşınmıyor")
    func gpsIsStripped() throws {
        let input = try makeImageData(width: 400, height: 300, withGPS: true)
        #expect(try inspect(input).properties[kCGImagePropertyGPSDictionary] != nil)

        let output = try PhotoProcessor.process(input)
        #expect(try inspect(output).properties[kCGImagePropertyGPSDictionary] == nil)
    }

    @Test("Görüntü olmayan veri hata veriyor")
    func garbageThrows() {
        #expect(throws: PhotoProcessor.Failure.unreadable) {
            try PhotoProcessor.process(Data("bu bir fotoğraf değil".utf8))
        }
        #expect(throws: PhotoProcessor.Failure.unreadable) {
            try PhotoProcessor.process(Data())
        }
    }

    @Test("Arka plan sürümü aynı sonucu veriyor")
    func asyncPrepareMatches() async throws {
        let input = try makeImageData(width: 3000, height: 1000)
        let output = try await PhotoProcessor.prepare(input)
        let info = try inspect(output)
        #expect(info.width == 1600)
        #expect(info.height == 533)
    }
}
