//
//  NetworkingTests.swift
//  Smokeless Tests
//

import Testing
import Foundation
@testable import Smokeless

// MARK: - Sahte ağ katmanı

/// `URLSession`'ı ağa çıkmadan test etmenin standart yolu.
///
/// `URLProtocol` `URLSession`'ın en alt katmanı — normalde HTTP/HTTPS'i o yürütür.
/// Kendi alt sınıfımızı yazıp session'a "isteklerini buna ver" dediğimizde, gerçek
/// soket hiç açılmıyor; yanıtı biz uyduruyoruz.
///
/// Kazancı: sunucu 500 dönerse ne olur, JSON bozuksa ne olur, bağlantı koparsa ne
/// olur — hepsini **deterministik** olarak deneyebiliyoruz. Gerçek sunucuya
/// bağlanan test yavaş, kırılgan ve internetsiz makinede çalışmaz.
nonisolated final class StubURLProtocol: URLProtocol, @unchecked Sendable {

    /// Her testin kendi yanıtını kurduğu yer.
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

// MARK: - Testler

/// `.serialized` — bu suite paylaşılan bir statik değişken (`StubURLProtocol.handler`)
/// kullanıyor. Paralel çalışsalardı testler birbirinin yanıtını ezerdi.
@Suite("LiveQuoteService", .serialized)
struct LiveQuoteServiceTests {

    private func makeService() -> LiveQuoteService {
        let configuration = URLSessionConfiguration.ephemeral
        configuration.protocolClasses = [StubURLProtocol.self]
        return LiveQuoteService(session: URLSession(configuration: configuration))
    }

    private func response(_ status: Int) -> HTTPURLResponse {
        HTTPURLResponse(
            url: URL(string: "https://dummyjson.com/quotes/random")!,
            statusCode: status,
            httpVersion: nil,
            headerFields: nil
        )!
    }

    @Test("200 + geçerli JSON → Quote")
    func decodesSuccessfulResponse() async throws {
        StubURLProtocol.handler = { [self] _ in
            (response(200), Data(#"{"id": 42, "quote": "Devam et.", "author": "Biri"}"#.utf8))
        }
        defer { StubURLProtocol.handler = nil }

        let quote = try await makeService().randomQuote()

        #expect(quote.id == 42)
        #expect(quote.text == "Devam et.")
        #expect(quote.author == "Biri")
    }

    @Test("Sunucu hatası → .badStatus", arguments: [400, 404, 500, 503])
    func mapsBadStatusCodes(status: Int) async {
        StubURLProtocol.handler = { [self] _ in (response(status), Data("{}".utf8)) }
        defer { StubURLProtocol.handler = nil }

        await #expect(throws: QuoteServiceError.badStatus(status)) {
            try await makeService().randomQuote()
        }
    }

    @Test("200 ama bozuk JSON → .decodingFailed")
    func mapsDecodingFailure() async {
        StubURLProtocol.handler = { [self] _ in
            (response(200), Data("<html>404 sayfası</html>".utf8))
        }
        defer { StubURLProtocol.handler = nil }

        await #expect(throws: QuoteServiceError.decodingFailed) {
            try await makeService().randomQuote()
        }
    }

    @Test("Eksik alan → .decodingFailed")
    func missingFieldFails() async {
        StubURLProtocol.handler = { [self] _ in
            (response(200), Data(#"{"id": 1, "author": "X"}"#.utf8))
        }
        defer { StubURLProtocol.handler = nil }

        await #expect(throws: QuoteServiceError.decodingFailed) {
            try await makeService().randomQuote()
        }
    }

    @Test("Bağlantı yok → .offline")
    func mapsOfflineError() async {
        StubURLProtocol.handler = { _ in throw URLError(.notConnectedToInternet) }
        defer { StubURLProtocol.handler = nil }

        await #expect(throws: QuoteServiceError.offline) {
            try await makeService().randomQuote()
        }
    }

    /// Kurumsal ağda gerçekten yaşadığımız durum: TLS araya girme.
    @Test(
        "Sertifika sorunları → .tlsFailure",
        arguments: [
            URLError.Code.secureConnectionFailed,
            .serverCertificateUntrusted,
            .serverCertificateHasUnknownRoot,
            .serverCertificateHasBadDate
        ]
    )
    func mapsTLSErrors(code: URLError.Code) async {
        StubURLProtocol.handler = { _ in throw URLError(code) }
        defer { StubURLProtocol.handler = nil }

        await #expect(throws: QuoteServiceError.tlsFailure) {
            try await makeService().randomQuote()
        }
    }

    @Test("İptal → .cancelled")
    func mapsCancellation() async {
        StubURLProtocol.handler = { _ in throw URLError(.cancelled) }
        defer { StubURLProtocol.handler = nil }

        await #expect(throws: QuoteServiceError.cancelled) {
            try await makeService().randomQuote()
        }
    }

    @Test("Tanınmayan ağ hatası → .unknown")
    func mapsUnknownError() async {
        StubURLProtocol.handler = { _ in throw URLError(.badServerResponse) }
        defer { StubURLProtocol.handler = nil }

        await #expect(throws: QuoteServiceError.unknown) {
            try await makeService().randomQuote()
        }
    }
}

// MARK: - Önbellek

@Suite("Günlük önbellek")
@MainActor
struct QuoteCacheTests {

    /// Her test kendi UserDefaults alanını alıyor — `.standard` kullansaydık
    /// testler birbirini ve simülatörün gerçek verisini kirletirdi.
    private func makeDefaults() -> UserDefaults {
        let suite = "test-\(UUID().uuidString)"
        return UserDefaults(suiteName: suite)!
    }

    private let calendar: Calendar = {
        var cal = Calendar(identifier: .gregorian)
        cal.timeZone = TimeZone(secondsFromGMT: 0)!
        return cal
    }()

    private let now = Date(timeIntervalSince1970: 1_700_000_000)

    @Test("İlk yükleme ağa çıkıyor")
    func firstLoadHitsNetwork() async {
        let service = CountingQuoteService()
        let store = MotivationStore(service: service, defaults: makeDefaults(), calendar: calendar)

        await store.loadIfNeeded(now: now)

        #expect(await service.callCount == 1)
    }

    @Test("Aynı gün ikinci açılışta ağa çıkmıyor")
    func sameDayUsesCache() async {
        let defaults = makeDefaults()
        let service = CountingQuoteService()

        let first = MotivationStore(service: service, defaults: defaults, calendar: calendar)
        await first.loadIfNeeded(now: now)

        // Uygulama kapanıp açılmış gibi: yeni store, aynı depolama.
        let second = MotivationStore(service: service, defaults: defaults, calendar: calendar)
        await second.loadIfNeeded(now: now.addingTimeInterval(3_600))

        #expect(await service.callCount == 1)
        #expect(second.state == first.state)
    }

    @Test("Ertesi gün yeniden çekiliyor")
    func nextDayRefetches() async {
        let defaults = makeDefaults()
        let service = CountingQuoteService()

        let first = MotivationStore(service: service, defaults: defaults, calendar: calendar)
        await first.loadIfNeeded(now: now)

        let second = MotivationStore(service: service, defaults: defaults, calendar: calendar)
        await second.loadIfNeeded(now: now.addingTimeInterval(86_400))

        #expect(await service.callCount == 2)
    }

    @Test("reload önbelleği atlıyor")
    func reloadBypassesCache() async {
        let defaults = makeDefaults()
        let service = CountingQuoteService()
        let store = MotivationStore(service: service, defaults: defaults, calendar: calendar)

        await store.loadIfNeeded(now: now)
        await store.reload(now: now)

        #expect(await service.callCount == 2)
    }

    @Test("Ağ hatası önbelleği bozmuyor")
    func failureLeavesCacheIntact() async {
        let defaults = makeDefaults()
        let quote = Quote(id: 1, text: "Sabit", author: "Biri")

        let good = MotivationStore(
            service: PreviewQuoteService(result: .success(quote)),
            defaults: defaults, calendar: calendar
        )
        await good.loadIfNeeded(now: now)

        let bad = MotivationStore(
            service: PreviewQuoteService(result: .failure(.offline)),
            defaults: defaults, calendar: calendar
        )
        await bad.loadIfNeeded(now: now)

        // Önbellek dolu olduğu için servise hiç gitmedi, offline hatası görünmedi.
        #expect(bad.state == .loaded(quote))
    }
}

