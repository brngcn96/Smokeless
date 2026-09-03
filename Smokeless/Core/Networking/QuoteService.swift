//
//  QuoteService.swift
//  Smokeless
//

import Foundation

// MARK: - Sözleşme

/// Söz getiren şeyin sözleşmesi.
///
/// **Neden protokol:** `MotivationStore` gerçek ağa değil, bu sözleşmeye bağımlı.
/// Testte sahte bir uygulama verip ağa hiç çıkmadan tüm durumları
/// (başarı, hata, yavaş yanıt) deneyebiliyoruz. `QuitCalculator`'da `now`'ı
/// parametre yapmakla aynı fikir: **bağımlılığı dışarıdan al.**
protocol QuoteService: Sendable {
    func randomQuote() async throws(QuoteServiceError) -> Quote
}

/// Servisin atabileceği hataların tamamı.
///
/// Ham `URLError` sızdırmıyoruz: arayüz "ağ yok" ile "sunucu 500 döndü" arasındaki
/// farkı bilmeli, ama `NSURLErrorDomain` kodlarını bilmek zorunda olmamalı.
nonisolated enum QuoteServiceError: Error, Equatable {
    case offline
    case tlsFailure
    case badStatus(Int)
    case decodingFailed
    case cancelled
    case unknown

    var message: LocalizedStringResource {
        switch self {
        case .offline: "İnternet bağlantısı yok."
        case .tlsFailure: "Güvenli bağlantı kurulamadı. Kurumsal ağ, VPN veya güvenlik duvarı araya giriyor olabilir."
        case .badStatus(let code): "Sunucu yanıt vermedi (\(code))."
        case .decodingFailed: "Yanıt beklenen biçimde değil."
        case .cancelled: "İstek iptal edildi."
        case .unknown: "Bilinmeyen bir hata oluştu."
        }
    }
}

// MARK: - Gerçek uygulama

nonisolated struct LiveQuoteService: QuoteService {

    private let session: URLSession
    private let endpoint = URL(string: "https://dummyjson.com/quotes/random")!

    init(session: URLSession = .shared) {
        self.session = session
    }

    func randomQuote() async throws(QuoteServiceError) -> Quote {
        let data: Data
        let response: URLResponse

        // `URLSession` `any Error` atıyor; biz onu kendi hata tipimize çeviriyoruz.
        // Typed throws'un bedeli bu dönüşüm, kazancı ise çağıran tarafın tam olarak
        // neyle karşılaşacağını bilmesi.
        do {
            (data, response) = try await session.data(from: endpoint)
        } catch let error as URLError {
            switch error.code {
            case .notConnectedToInternet, .networkConnectionLost, .dataNotAllowed:
                throw .offline
            case .cancelled:
                throw .cancelled
            case .secureConnectionFailed,
                 .serverCertificateUntrusted,
                 .serverCertificateHasBadDate,
                 .serverCertificateHasUnknownRoot,
                 .serverCertificateNotYetValid,
                 .clientCertificateRejected:
                // Simülatörde en sık sebebi: kurumsal ağ HTTPS'i araya girip kendi
                // sertifikasıyla imzalıyor, ama o kök sertifika simülatörün güven
                // deposunda yok. Mac'te `curl` çalıştığı hâlde uygulama çalışmaz.
                // Çözüm: `xcrun simctl keychain booted add-root-cert <kök.pem>`
                throw .tlsFailure
            default:
                throw .unknown
            }
        } catch is CancellationError {
            throw .cancelled
        } catch {
            throw .unknown
        }

        // HTTP durum kodu kontrolü. Bunu atlarsan 404 sayfasının HTML'ini
        // JSON sanıp çözmeye çalışırsın ve hata mesajın yanıltıcı olur.
        if let http = response as? HTTPURLResponse, !(200..<300).contains(http.statusCode) {
            throw .badStatus(http.statusCode)
        }

        do {
            return try JSONDecoder().decode(Quote.self, from: data)
        } catch {
            throw .decodingFailed
        }
    }
}
