//
//  NetworkingTests.swift
//  Smokeless Tests
//

import Testing
import Foundation
@testable import Smokeless

// MARK: - Sahte transport

/// `HTTPTransport` seam'inin karşılığı: ağ hiç devreye girmeden yanıt uydurmak.
///
/// **Aşağıdaki `StubURLProtocol` ile karşılaştır.** İkisi de aynı işi yapıyor ama:
///
/// | | `StubURLProtocol` | `MockTransport` |
/// |---|---|---|
/// | Boyut | ~25 satır, `URLProtocol` alt sınıfı | 5 satır, `struct` |
/// | Durum | `static var handler` — paylaşılan | Örneğe ait, paylaşım yok |
/// | Paralellik | `.serialized` şart | Testler paralel koşabilir |
/// | Kurulum | `URLSessionConfiguration` + `protocolClasses` | `init` |
///
/// Fark seam'in nerede olduğundan geliyor: `StubURLProtocol` `URLSession`'ın *altına*
/// giriyor, `MockTransport` ise `URLSession`'ın *yerine* geçiyor. Bağımlılığı
/// protokolle dışarı almanın somut bedeli/kazancı bu tablo.
nonisolated struct MockTransport: HTTPTransport {

    let handler: @Sendable (URLRequest) throws -> (Data, HTTPURLResponse)

    func send(_ request: URLRequest) async throws -> (Data, HTTPURLResponse) {
        try handler(request)
    }

    /// Verilen durum kodu ve gövdeyle yanıt veren transport.
    static func responding(status: Int = 200, body: String) -> MockTransport {
        MockTransport { request in
            let response = HTTPURLResponse(
                url: request.url!,
                statusCode: status,
                httpVersion: nil,
                headerFields: nil
            )!
            return (Data(body.utf8), response)
        }
    }

    /// Hep hata atan transport.
    static func failing(with error: any Error) -> MockTransport {
        MockTransport { _ in throw error }
    }
}

private let quoteJSON = #"{"id": 42, "quote": "Devam et.", "author": "Biri"}"#

// MARK: - Hata eşlemesi

/// `NetworkError.init(_:)`'in şartnamesi.
///
/// Bu suite eşleme yazılmadan **önce** yazıldı ve kırmızıydı: hangi `URLError.Code`'un
/// nereye düşeceğini kod değil bu dosya söylüyordu. Eşleme tamamlanınca yeşile döndü.
/// Testin spec olarak kullanılması bu — davranışı önce burada tarif et, sonra yaz.
@Suite("NetworkError eşlemesi")
struct NetworkErrorMappingTests {

    @Test(
        "Bağlantı hataları → .offline",
        arguments: [
            URLError.Code.notConnectedToInternet,
            .networkConnectionLost,
            .dataNotAllowed
        ]
    )
    func mapsOfflineErrors(code: URLError.Code) {
        #expect(NetworkError(URLError(code)) == .offline)
    }

    /// Kurumsal ağda gerçekten yaşadığımız durum: TLS araya girme.
    /// Simülatörde çözümü: `xcrun simctl keychain booted add-root-cert <kök.pem>`
    @Test(
        "Sertifika sorunları → .tlsFailure",
        arguments: [
            URLError.Code.secureConnectionFailed,
            .serverCertificateUntrusted,
            .serverCertificateHasUnknownRoot,
            .serverCertificateHasBadDate,
            .serverCertificateNotYetValid,
            .clientCertificateRejected
        ]
    )
    func mapsTLSErrors(code: URLError.Code) {
        #expect(NetworkError(URLError(code)) == .tlsFailure)
    }

    /// Faz 6'da eklenen yeni case. Kullanıcı için "internet yok" ile "sunucu ağır"
    /// farklı şeyler; ikincisinde tekrar denemek mantıklı.
    @Test("Zaman aşımı → .timedOut")
    func mapsTimeout() {
        #expect(NetworkError(URLError(.timedOut)) == .timedOut)
    }

    @Test("İptal → .cancelled")
    func mapsCancellation() {
        #expect(NetworkError(URLError(.cancelled)) == .cancelled)
    }

    @Test("CancellationError de iptal sayılıyor")
    func mapsStructuredCancellation() {
        #expect(NetworkError(CancellationError()) == .cancelled)
    }

    @Test("Tanınmayan hata → .unknown")
    func mapsUnknown() {
        #expect(NetworkError(URLError(.badServerResponse)) == .unknown)
    }

    /// Zincirin altındaki bir decorator kendi `NetworkError`'ını atarsa
    /// `.unknown`'a düşmemeli.
    @Test("Zaten NetworkError olan sarmalanmıyor")
    func passesThroughKnownError() {
        #expect(NetworkError(NetworkError.badStatus(503)) == .badStatus(503))
    }
}

// MARK: - Endpoint

@Suite("Endpoint")
struct EndpointTests {

    @Test("randomQuote doğru URL'i kuruyor")
    func buildsQuoteRequest() {
        let request = Endpoint.randomQuote.makeRequest()

        #expect(request.url?.absoluteString == "https://dummyjson.com/quotes/random")
        #expect(request.httpMethod == "GET")
    }

    /// Sorgu parametresi yokken URL'in sonunda yalnız bir `?` kalmamalı.
    @Test("Sorgusuz endpoint'te soru işareti yok")
    func omitsEmptyQuery() {
        #expect(Endpoint.randomQuote.makeRequest().url?.query() == nil)
    }

    @Test("airQuality parametreleri sorguya yazıyor")
    func buildsAirQualityRequest() throws {
        let request = Endpoint.airQuality(latitude: 41.01, longitude: 28.98).makeRequest()
        let url = try #require(request.url)

        #expect(url.host() == "air-quality-api.open-meteo.com")
        #expect(url.path() == "/v1/air-quality")

        let items = try #require(URLComponents(url: url, resolvingAgainstBaseURL: false)?.queryItems)
        #expect(items.contains(URLQueryItem(name: "hourly", value: "pm2_5,european_aqi")))
        #expect(items.contains(URLQueryItem(name: "timezone", value: "auto")))
        #expect(items.contains(URLQueryItem(name: "forecast_days", value: "1")))
    }

    /// Faz 7'nin tersi yönde dersi: makinenin okuyacağı sayı **yerelleştirilmez**.
    /// `.formatted()` kullanılsaydı Türkçe yerelde `latitude=41,01` yazardı ve
    /// sunucu isteği reddederdi.
    @Test("Koordinatlar ondalık nokta ile yazılıyor, virgülle değil")
    func usesDecimalPointForCoordinates() throws {
        let request = Endpoint.airQuality(latitude: 41.01, longitude: 28.98).makeRequest()
        let url = try #require(request.url)
        let items = try #require(URLComponents(url: url, resolvingAgainstBaseURL: false)?.queryItems)

        #expect(items.contains(URLQueryItem(name: "latitude", value: "41.01")))
        #expect(items.contains(URLQueryItem(name: "longitude", value: "28.98")))
    }

    /// `decode` closure'ının iki adımı birden yaptığı yer: çöz + domain'e çevir.
    @Test("airQuality decode'u wire format'ı domain'e çeviriyor")
    func decodesAirQualityIntoDomain() throws {
        let json = Data("""
        {
          "utc_offset_seconds": 10800,
          "hourly": {
            "time": ["2026-09-03T00:00", "2026-09-03T01:00"],
            "pm2_5": [11.9, null],
            "european_aqi": [34, 33]
          }
        }
        """.utf8)

        let points = try Endpoint.airQuality(latitude: 0, longitude: 0).decode(json)

        // İkinci saatin pm2.5'i eksik — o nokta hiç üretilmiyor.
        #expect(points.count == 1)
        #expect(points.first?.pm25 == 11.9)
        #expect(points.first?.aqi == 34)
        #expect(points.first?.band == .fair)
    }
}

// MARK: - Client

/// `.serialized` **yok** — `MockTransport` paylaşılan durum tutmadığı için
/// bu testler paralel koşabiliyor.
@Suite("APIClient")
struct APIClientTests {

    @Test("200 + geçerli JSON → çözülmüş değer")
    func decodesSuccessfulResponse() async throws {
        let client = APIClient(transport: MockTransport.responding(body: quoteJSON))

        let quote = try await client.send(.randomQuote)

        #expect(quote.id == 42)
        #expect(quote.text == "Devam et.")
        #expect(quote.author == "Biri")
    }

    @Test("Sunucu hatası → .badStatus", arguments: [400, 404, 500, 503])
    func mapsBadStatusCodes(status: Int) async {
        let client = APIClient(transport: MockTransport.responding(status: status, body: "{}"))

        await #expect(throws: NetworkError.badStatus(status)) {
            try await client.send(.randomQuote)
        }
    }

    /// Durum kodu kontrolünü atlasaydık 404 sayfasının HTML'ini JSON sanıp
    /// çözmeye çalışır, kullanıcıya yanlış hatayı gösterirdik.
    @Test("200 ama bozuk JSON → .decodingFailed")
    func mapsDecodingFailure() async {
        let client = APIClient(transport: MockTransport.responding(body: "<html>404 sayfası</html>"))

        await #expect(throws: NetworkError.decodingFailed) {
            try await client.send(.randomQuote)
        }
    }

    @Test("Eksik alan → .decodingFailed")
    func missingFieldFails() async {
        let client = APIClient(transport: MockTransport.responding(body: #"{"id": 1, "author": "X"}"#))

        await #expect(throws: NetworkError.decodingFailed) {
            try await client.send(.randomQuote)
        }
    }

    @Test("Transport hatası NetworkError'a çevriliyor")
    func mapsTransportError() async {
        let client = APIClient(transport: MockTransport.failing(with: URLError(.cancelled)))

        await #expect(throws: NetworkError.cancelled) {
            try await client.send(.randomQuote)
        }
    }

    @Test("Endpoint'in metodu isteğe geçiyor")
    func passesMethodToTransport() async throws {
        let recorded = MockTransport { request in
            #expect(request.httpMethod == "GET")
            #expect(request.url?.path() == "/quotes/random")
            let response = HTTPURLResponse(url: request.url!, statusCode: 200, httpVersion: nil, headerFields: nil)!
            return (Data(quoteJSON.utf8), response)
        }

        _ = try await APIClient(transport: recorded).send(.randomQuote)
    }
}

// MARK: - Servis adaptörü

@Suite("LiveQuoteService")
struct LiveQuoteServiceTests {

    /// Servis artık ince bir adaptör; testi de o kadar. Ağ davranışının tamamı
    /// `APIClientTests`'te, bir kez.
    @Test("Endpoint'i client'a veriyor ve Quote döndürüyor")
    func returnsQuote() async throws {
        let service = LiveQuoteService(
            client: APIClient(transport: MockTransport.responding(body: quoteJSON))
        )

        let quote = try await service.randomQuote()

        #expect(quote.text == "Devam et.")
    }

    @Test("Hata olduğu gibi yukarı çıkıyor")
    func propagatesError() async {
        let service = LiveQuoteService(
            client: APIClient(transport: MockTransport.responding(status: 500, body: "{}"))
        )

        await #expect(throws: NetworkError.badStatus(500)) {
            try await service.randomQuote()
        }
    }
}

// MARK: - Gerçek URLSession yolu

/// `URLSession`'ı ağa çıkmadan test etmenin standart yolu.
///
/// `URLProtocol` `URLSession`'ın en alt katmanı — normalde HTTP/HTTPS'i o yürütür.
/// Kendi alt sınıfımızı yazıp session'a "isteklerini buna ver" dediğimizde, gerçek
/// soket hiç açılmıyor; yanıtı biz uyduruyoruz.
///
/// **Faz 6'da rolü daraldı.** Eskiden tüm ağ testleri bunun üstünden koşuyordu;
/// artık `MockTransport` var ve bu sınıfın tek işi kaldı: `URLSessionTransport`'un
/// kendisini doğrulamak. Seam'in *altındaki* tek şeyi test eden yer burası, ve
/// `URLSession` gerçekten devreye giren tek test suite'i.
nonisolated final class StubURLProtocol: URLProtocol, @unchecked Sendable {

    nonisolated(unsafe) static var handler: (@Sendable (URLRequest) throws -> (HTTPURLResponse, Data))?

    override class func canInit(with request: URLRequest) -> Bool { true }
    override class func canonicalRequest(for request: URLRequest) -> URLRequest { request }

    override func startLoading() {
        guard let handler = Self.handler else {
            client?.urlProtocol(self, didFailWithError: URLError(.unknown))
            return
        }

        do {
            let (response, data) = try handler(request)
            client?.urlProtocol(self, didReceive: response, cacheStoragePolicy: .notAllowed)
            client?.urlProtocol(self, didLoad: data)
            client?.urlProtocolDidFinishLoading(self)
        } catch {
            client?.urlProtocol(self, didFailWithError: error)
        }
    }

    override func stopLoading() {}
}

/// `.serialized` — paylaşılan bir statik değişken (`StubURLProtocol.handler`)
/// kullanıyor. Paralel çalışsalardı testler birbirinin yanıtını ezerdi.
/// (`MockTransport` tabanlı suite'lerde bu kısıt yok.)
@Suite("URLSessionTransport", .serialized)
struct URLSessionTransportTests {

    private func makeTransport() -> URLSessionTransport {
        let configuration = URLSessionConfiguration.ephemeral
        configuration.protocolClasses = [StubURLProtocol.self]
        return URLSessionTransport(session: URLSession(configuration: configuration))
    }

    private let url = URL(string: "https://dummyjson.com/quotes/random")!

    @Test("Yanıtı HTTPURLResponse olarak yukarı veriyor")
    func returnsHTTPResponse() async throws {
        StubURLProtocol.handler = { [url] _ in
            (HTTPURLResponse(url: url, statusCode: 204, httpVersion: nil, headerFields: nil)!, Data())
        }
        defer { StubURLProtocol.handler = nil }

        let (data, response) = try await makeTransport().send(URLRequest(url: url))

        #expect(response.statusCode == 204)
        #expect(data.isEmpty)
    }

    /// Transport hatayı **çevirmiyor**, olduğu gibi yukarı bırakıyor.
    /// Çeviri `APIClient`'ın işi; transport sadece taşıyor.
    @Test("URLError olduğu gibi yüzeye çıkıyor")
    func surfacesURLError() async {
        StubURLProtocol.handler = { _ in throw URLError(.notConnectedToInternet) }
        defer { StubURLProtocol.handler = nil }

        // Hatanın **tipini** yakalayıp `code`'una bakıyoruz, hatanın kendisini
        // eşitlikle karşılaştırmıyoruz: `URLSession` yoldan geçerken `URLError`'a
        // kendi `UserInfo`'sunu ekliyor (`_NSURLErrorRelatedURLSessionTaskErrorKey`),
        // dolayısıyla `URLError(.notConnectedToInternet)` ile eşit çıkmıyor.
        let error = await #expect(throws: URLError.self) {
            try await makeTransport().send(URLRequest(url: url))
        }

        #expect(error?.code == .notConnectedToInternet)
    }
}

@Suite("AirQualityWire")
struct AirQualityWireTests {

    private func json(time: String, pm25: String, aqi: String) -> Data {
        Data("""
        {"utc_offset_seconds": 0, "hourly": {"time": \(time), "pm2_5": \(pm25), "european_aqi": \(aqi)}}
        """.utf8)
    }

    @Test("Diziler hizalı değilse .decodingFailed")
    func mismatchedLengthsThrow() {
        let data = json(
            time: #"["2026-09-03T00:00", "2026-09-03T01:00"]"#,
            pm25: "[11.9]",
            aqi: "[34, 33]"
        )

        #expect(throws: NetworkError.decodingFailed) {
            try JSONDecoder().decode(AirQualityWire.self, from: data).makePoints()
        }
    }

    @Test("AQI eksik olan saat eleniyor")
    func dropsHoursWithMissingAQI() throws {
        let data = json(
            time: #"["2026-09-03T00:00", "2026-09-03T01:00"]"#,
            pm25: "[11.9, 11.3]",
            aqi: "[34, null]"
        )

        let points = try JSONDecoder().decode(AirQualityWire.self, from: data).makePoints()

        #expect(points.count == 1)
        #expect(points.first?.aqi == 34)
    }

    @Test("Hiç ölçüm yoksa boş dizi, hata değil")
    func emptyIsNotAnError() throws {
        let points = try JSONDecoder().decode(
            AirQualityWire.self, from: json(time: "[]", pm25: "[]", aqi: "[]")
        ).makePoints()

        #expect(points.isEmpty)
    }
}

@Suite("LoggingTransport")
struct LoggingTransportTests {

    private let request = URLRequest(url: URL(string: "https://example.com/test")!)

    @Test("Yanıtı olduğu gibi geçiriyor")
    func passesResponseThrough() async throws {
        let transport = LoggingTransport(
            wrapped: MockTransport.responding(status: 201, body: "merhaba")
        )

        let (data, response) = try await transport.send(request)

        #expect(response.statusCode == 201)
        #expect(String(decoding: data, as: UTF8.self) == "merhaba")
    }

    @Test("Hatayı yutmuyor, aynen yukarı bırakıyor")
    func rethrowsError() async {
        let transport = LoggingTransport(
            wrapped: MockTransport.failing(with: URLError(.timedOut))
        )

        let error = await #expect(throws: URLError.self) {
            try await transport.send(request)
        }

        #expect(error?.code == .timedOut)
    }
}

// MARK: - Hava kalitesi

@Suite("AirQualityStore")
@MainActor
struct AirQualityStoreTests {

    private func point(hoursAgo: Int, pm25: Double = 10, aqi: Int = 30) -> AirQualityPoint {
        AirQualityPoint(
            date: Date(timeIntervalSince1970: 1_700_000_000).addingTimeInterval(-Double(hoursAgo) * 3600),
            pm25: pm25,
            aqi: aqi
        )
    }

    @Test("Başarılı istek loaded'a geçiriyor")
    func loadsPoints() async {
        let store = AirQualityStore(service: PreviewAirQualityService(result: .success([point(hoursAgo: 0)])))
        await store.reload(latitude: 41, longitude: 29)
        #expect(store.state == .loaded([point(hoursAgo: 0)]))
    }

    @Test("Hata failed'a geçiriyor")
    func propagatesError() async {
        let store = AirQualityStore(service: PreviewAirQualityService(result: .failure(.offline)))
        await store.reload(latitude: 41, longitude: 29)
        #expect(store.state == .failed(.offline))
    }

    @Test("İptal hata sayılmıyor")
    func cancellationIsNotAnError() async {
        let store = AirQualityStore(service: PreviewAirQualityService(result: .failure(.cancelled)))
        await store.reload(latitude: 41, longitude: 29)
        #expect(store.state == .idle)
    }

    @Test("current: gelecek saatleri atlıyor")
    func currentSkipsFuturePoints() {
        let now = Date(timeIntervalSince1970: 1_700_000_000)
        let points = [point(hoursAgo: 2), point(hoursAgo: 1), point(hoursAgo: -3)]
        #expect(points.current(at: now)?.date == point(hoursAgo: 1).date)
    }

    @Test("current: hepsi gelecekteyse nil")
    func currentReturnsNilWhenAllFuture() {
        let now = Date(timeIntervalSince1970: 1_700_000_000)
        #expect([point(hoursAgo: -1)].current(at: now) == nil)
    }

    @Test("current: boş dizide nil")
    func currentOnEmpty() {
        #expect([AirQualityPoint]().current(at: .now) == nil)
    }
}
