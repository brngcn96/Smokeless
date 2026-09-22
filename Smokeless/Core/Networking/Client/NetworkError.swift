//
//  NetworkError.swift
//  Smokeless
//

import Foundation

// MARK: - Hata

/// Ağ katmanının atabileceği hataların tamamı.
///
/// Faz 6 öncesi bu enum **iki kez** vardı: `QuoteServiceError` ve `AirQualityError`.
/// Case'leri birebir aynıydı, `URLError` eşlemeleri de öyle. İkinci kopyayı yazarken
/// belliydi zaten — `AirQualityService` içinde iki yerde "Görev 6'da birleşecek"
/// notu duruyordu. Üçüncü endpoint gelseydi üçüncü kopya gelecekti.
///
/// **Ham `URLError` sızdırmıyoruz:** arayüz "ağ yok" ile "sunucu 500 döndü"
/// arasındaki farkı bilmeli, ama `NSURLErrorDomain` kodlarını bilmek zorunda olmamalı.
///
/// **`message` burada yok** — kasıtlı, ve ilk taslakta yanlış yerdeydi. Bu tip
/// `Client/` içinde, yani ileride ayrı bir modüle bölünebilecek yerde duruyor;
/// transport seviyesindeki bir tipin ekranda ne yazacağını bilmesi o modülü
/// yerelleştirmeye bağımlı yapardı. Karşılığı `DesignSystem/NetworkError+Message.swift`.
nonisolated enum NetworkError: Error, Equatable {
    case offline
    case timedOut
    case tlsFailure
    case badStatus(Int)
    case decodingFailed
    case cancelled
    case unknown
}

// MARK: - Ham hatadan eşleme

extension NetworkError {

    /// Alt katmandan gelen ham hatayı bizim tipimize çevirir.
    ///
    /// Tek giriş noktası: `APIClient` transport'tan ne çıkarsa buraya veriyor.
    /// Eskiden bu `switch` iki dosyada ayrı ayrı yaşıyordu.
    init(_ error: any Error) {

        // Zincirin alt halkalarından biri zaten bizim tipimizi attıysa sarmalamıyoruz.
        // (Bir decorator kendi `NetworkError`'ını fırlatırsa `.unknown`'a düşmesin.)
        if let known = error as? NetworkError {
            self = known
            return
        }

        // `Task` iptali `URLError` olarak değil, ayrı bir tip olarak da gelebiliyor.
        if error is CancellationError {
            self = .cancelled
            return
        }

        guard let urlError = error as? URLError else {
            self = .unknown
            return
        }

        switch urlError.code {
        case .notConnectedToInternet, .networkConnectionLost, .dataNotAllowed:
            self = .offline
        case .timedOut:
            self = .timedOut
        case .secureConnectionFailed,
             .serverCertificateUntrusted,
             .serverCertificateHasUnknownRoot,
             .serverCertificateHasBadDate,
             .serverCertificateNotYetValid,
             .clientCertificateRejected:
            self = .tlsFailure
        case .cancelled:
            self = .cancelled
        default:
            self = .unknown
        }
    }
}
