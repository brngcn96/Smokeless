//
//  PhotoProcessor.swift
//  Smokeless
//
//  Created by Baran Göcen on 7.12.2026.
//

import Foundation
import ImageIO
import UniformTypeIdentifiers

/// Seçilen ya da çekilen fotoğrafı saklanacak hale getirir: küçültür, dik çevirir,
/// JPEG olarak sıkıştırır.
///
/// Neden gerekli: bir iPhone fotoğrafı 12–48 megapiksel, HEIC olarak birkaç MB,
/// belleğe açıldığında ise onlarca MB (her piksel 4 bayt). Bugün kartında en fazla
/// ekran genişliğinde gösterilecek; 1600 piksellik uzun kenar Retina ekranda bile
/// yetiyor ve birkaç yüz KB tutuyor.
///
/// Neden ImageIO, neden `UIImage` değil: `UIImage(data:)` ile açıp
/// `UIGraphicsImageRenderer` ile küçültmek önce görüntünün tamamını belleğe açar.
/// `CGImageSourceCreateThumbnailAtIndex` ise dosyayı küçültürken okuyor; tam boyutlu
/// görüntü hiç oluşmuyor. Ayrıca UIKit'e bağlı olmadığı için testte rahat çalışıyor.
///
/// Gizlilik: çıktıya yalnızca pikseller yazılıyor. Kaynağın EXIF'i (çekildiği yerin
/// GPS koordinatı, cihaz modeli) kopyalanmıyor.
nonisolated enum PhotoProcessor {

    /// Uzun kenarın üst sınırı (piksel).
    static let maxPixelSize = 1600

    /// JPEG kalitesi: 0 en küçük dosya, 1 en iyi görüntü. 0.8 gözle fark edilmeyen
    /// kayıpla dosyayı belirgin küçültüyor.
    static let compressionQuality = 0.8

    enum Failure: Error, Equatable {
        /// Veri bir görüntü değil ya da okunamadı.
        case unreadable
        /// JPEG yazılamadı.
        case encodingFailed
    }

    /// Ağır işi ana thread'den uzakta yapan sürüm. Ekranlar bunu çağırıyor.
    ///
    /// `@concurrent`: Approachable Concurrency'de `nonisolated async` bir fonksiyon
    /// çağıranın actor'ünde koşuyor (`MainActor`'dan çağrıldıysa ana thread'de). Bu
    /// işaret "her zaman arka plandaki havuzda koş" diyor; büyük bir fotoğrafı
    /// küçültürken arayüz donmuyor.
    @concurrent
    static func prepare(
        _ data: Data,
        maxPixelSize: Int = maxPixelSize,
        quality: Double = compressionQuality
    ) async throws(Failure) -> Data {
        try process(data, maxPixelSize: maxPixelSize, quality: quality)
    }

    /// Asıl iş, senkron. Testler doğrudan bunu çağırıyor.
    static func process(
        _ data: Data,
        maxPixelSize: Int = maxPixelSize,
        quality: Double = compressionQuality
    ) throws(Failure) -> Data {
        // Kaynağı açmak görüntüyü çözmüyor; yalnızca başlığı okuyor.
        let sourceOptions = [kCGImageSourceShouldCache: false] as CFDictionary
        guard let source = CGImageSourceCreateWithData(data as CFData, sourceOptions),
              CGImageSourceGetCount(source) > 0
        else { throw .unreadable }

        let thumbnailOptions = [
            // Dosyada gömülü küçük önizleme olsa bile asıl görüntüden üret (gömülü
            // olan genelde 160 piksel ve bulanık).
            kCGImageSourceCreateThumbnailFromImageAlways: true,
            // EXIF'teki yönü piksellere uygula: telefon dik tutulup çekilen fotoğraf
            // dosyada yatık durur, yanında "90° çevir" notu olur. Not çıktıya
            // taşınmadığı için pikselleri burada çeviriyoruz.
            kCGImageSourceCreateThumbnailWithTransform: true,
            // Uzun kenar en fazla bu kadar; küçük görüntü büyütülmüyor.
            kCGImageSourceThumbnailMaxPixelSize: maxPixelSize,
            // Çözme işini şimdi, bu thread'de yap; ilk çizimde ana thread'de değil.
            kCGImageSourceShouldCacheImmediately: true,
        ] as CFDictionary

        guard let image = CGImageSourceCreateThumbnailAtIndex(source, 0, thumbnailOptions) else {
            throw .unreadable
        }

        let output = NSMutableData()
        guard let destination = CGImageDestinationCreateWithData(
            output, UTType.jpeg.identifier as CFString, 1, nil
        ) else { throw .encodingFailed }

        let destinationOptions = [
            kCGImageDestinationLossyCompressionQuality: quality,
        ] as CFDictionary
        CGImageDestinationAddImage(destination, image, destinationOptions)

        guard CGImageDestinationFinalize(destination) else { throw .encodingFailed }
        return output as Data
    }
}
