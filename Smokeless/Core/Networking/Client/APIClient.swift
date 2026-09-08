//
//  APIClient.swift
//  Smokeless
//

import Foundation

/// Uç nokta tarifini çalıştıran şey.
///
/// Bu dosyada `Quote`, `AirQuality`, `dummyjson`, `open-meteo` kelimelerinin hiçbiri
/// geçmiyor — ve geçmemeli. **Üçüncü uç noktayı eklerken bu dosya açılmıyor**;
/// Open/Closed prensibinin somut hâli bu. Eskiden her yeni servis, aşağıdaki dört
/// adımı kendi içinde baştan yazıyordu.
nonisolated struct APIClient: Sendable {

    private let transport: any HTTPTransport

    init(transport: any HTTPTransport) {
        self.transport = transport
    }

    /// Uygulamanın kullandığı zincir. **Sarmalayıcıların sırası burada, tek yerde
    /// görünüyor** — bir `RetryingTransport` eklenecekse araya buraya giriyor.
    static let live = APIClient(
        transport: LoggingTransport(wrapped: URLSessionTransport())
    )

    // MARK: Gönderme

    /// Dört adım: isteği kur → transport'a ver → durum kodunu doğrula → çöz.
    ///
    /// Typed throws sayesinde çağıran taraf tam olarak neyle karşılaşacağını biliyor;
    /// bedeli, ham hatayı sınırda `NetworkError`'a çevirmek.
    func send<Response>(_ endpoint: Endpoint<Response>) async throws(NetworkError) -> Response {

        let request = endpoint.makeRequest()

        let data: Data
        let http: HTTPURLResponse
        do {
            (data, http) = try await transport.send(request)
        } catch {
            // Eşlemenin tamamı `NetworkError.init(_:)`'te. Eskiden bu `switch`
            // iki serviste ayrı ayrı vardı.
            throw NetworkError(error)
        }

        // Bunu atlarsan 404 sayfasının HTML'ini JSON sanıp çözmeye çalışırsın ve
        // kullanıcıya "Yanıt beklenen biçimde değil" dersin — yanıltıcı.
        guard (200..<300).contains(http.statusCode) else {
            throw .badStatus(http.statusCode)
        }

        do {
            return try endpoint.decode(data)
        } catch {
            throw .decodingFailed
        }
    }
}
