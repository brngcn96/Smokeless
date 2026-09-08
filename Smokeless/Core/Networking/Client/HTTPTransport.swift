//
//  HTTPTransport.swift
//  Smokeless
//

import Foundation
import OSLog

// MARK: - Sözleşme

/// Bir `URLRequest`'i gönderip yanıtı getiren şeyin sözleşmesi.
///
/// Katmanın **seam**'i burası: `APIClient` `URLSession`'a değil buna bağlı.
/// İki şeyi birden açıyor:
///
/// 1. **Test:** `MockTransport` verip ağ hiç devreye girmeden her senaryoyu
///    deneyebiliyoruz. Eskiden bunun için `URLProtocol` alt sınıfı yazmak
///    gerekiyordu (bkz. `StubURLProtocol`) — o hâlâ duruyor ama artık tek işi
///    `URLSessionTransport`'un kendisini doğrulamak.
/// 2. **Genişletme:** log, retry, auth gibi *kesişen ilgiler* `APIClient`'ı
///    değiştirmeden, sarmalayıcı (decorator) olarak eklenebiliyor.
///
/// `HTTPURLResponse` döndürüyor, `URLResponse` değil: cast'i burada bir kez
/// yapıyoruz, `APIClient` içinde `as?` kalmıyor.
///
/// **Neden typed throws yok:** transport genel altyapı; bir decorator kendi
/// hatasını atabilmeli. Ham hatayı `NetworkError`'a çevirmek `APIClient`'ın işi.
protocol HTTPTransport: Sendable {
    func send(_ request: URLRequest) async throws -> (Data, HTTPURLResponse)
}

// MARK: - Gerçek uygulama

/// `URLSession` üstünde çalışan transport. Katmanda `URLSession`'ı tanıyan tek yer.
///
/// Modüler bir projede bu dosya `Client/` modülünün en dış halkası olurdu:
/// içeride `HTTPRequest`/`HTTPResponse` (swift-http-types) taşınır, Foundation'ın
/// ağ tiplerine çeviri sadece burada yapılırdı.
nonisolated struct URLSessionTransport: HTTPTransport {

    private let session: URLSession

    /// Uygulamanın oturumu.
    ///
    /// İki servis de `URLSession.shared` kullanıyordu; yani **hiçbir zaman aşımı
    /// politikası yoktu** — varsayılan 60 saniye. Motivasyon kartı gibi bir yerde
    /// 60 saniye "yükleniyor" göstermek kabul edilemez.
    static let defaultSession: URLSession = {
        let configuration = URLSessionConfiguration.default
        configuration.timeoutIntervalForRequest = 15

        // ⚠️ `waitsForConnectivity`'yi bilerek **açmıyoruz**.
        //
        // Açık olsaydı, bağlantı yokken istek hemen hata vermez, bağlantı gelene
        // kadar `timeoutIntervalForResource` boyunca beklerdi — varsayılanı 7 gün.
        // Sonuç: uçak modunda kart sonsuza kadar "Yükleniyor…" kalırdı.
        //
        // Bizim arayüzümüz offline durumunu zaten düzgün karşılıyor: mesaj + "Tekrar
        // dene" butonu. O yüzden hızlı başarısız olmak (fail fast) doğru davranış.
        // Açmak isteseydin `timeoutIntervalForResource`'u da kısaltman gerekirdi.
        configuration.waitsForConnectivity = false

        return URLSession(configuration: configuration)
    }()

    init(session: URLSession = URLSessionTransport.defaultSession) {
        self.session = session
    }

    func send(_ request: URLRequest) async throws -> (Data, HTTPURLResponse) {
        let (data, response) = try await session.data(for: request)

        // HTTP dışı bir yanıt (örneğin `file://`) bize gelmemeli; gelirse
        // `APIClient` bunu `.unknown`'a çevirecek.
        guard let http = response as? HTTPURLResponse else {
            throw URLError(.badServerResponse)
        }

        return (data, http)
    }
}

// MARK: - Sarmalayıcı (decorator)

/// Her isteği ve sonucunu Console'a yazan transport.
///
/// **Decorator deseninin tamamı bu:** aynı protokole uyuyor, içinde protokolün
/// başka bir uygulamasını tutuyor, ona delege ederken araya davranış katıyor.
/// Combine'daki operatör zincirinin (`publisher.retry(3)`) async/await karşılığı.
///
/// Kazancı Open/Closed: log eklemek için `APIClient` veya `URLSessionTransport`
/// açılmadı. Aynı şekilde `RetryingTransport` veya `AuthenticatingTransport` da
/// eklenebilir — zincir `APIClient.live` içinde kuruluyor.
///
/// **Zincirin sırası anlamlıdır.** `LoggingTransport(wrapped: RetryingTransport(...))`
/// üç denemeyi tek satır gösterir; tersi üç ayrı satır. Hata ayıklarken ikincisi
/// daha faydalı.
nonisolated struct LoggingTransport: HTTPTransport {

    private let wrapped: any HTTPTransport
    private let logger = Logger(subsystem: "com.barangocen.smokeless", category: "network")

    init(wrapped: any HTTPTransport) {
        self.wrapped = wrapped
    }

    func send(_ request: URLRequest) async throws -> (Data, HTTPURLResponse) {
        let method = request.httpMethod ?? "?"
        let url = request.url?.absoluteString ?? "?"
        let start = ContinuousClock.now

        do {
            let (data, response) = try await wrapped.send(request)

            logger.debug("\(method, privacy: .public) \(url, privacy: .public) → \(response.statusCode) · \(Self.milliseconds(since: start))ms")

            return (data, response)
        } catch {
            logger.error("\(method, privacy: .public) \(url, privacy: .public) ✗ \(error.localizedDescription, privacy: .public) · \(Self.milliseconds(since: start))ms")
            throw error          // ← akışa karışmıyoruz
        }
    }

    /// Geçen süreyi milisaniye olarak verir.
    private static func milliseconds(since start: ContinuousClock.Instant) -> Int {
        let elapsed = ContinuousClock.now - start
        let (seconds, attoseconds) = elapsed.components
        return Int(seconds * 1_000 + attoseconds / 1_000_000_000_000_000)
    }
}
