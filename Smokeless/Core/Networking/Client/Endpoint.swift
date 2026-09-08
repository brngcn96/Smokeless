//
//  Endpoint.swift
//  Smokeless
//

import Foundation

// MARK: - Metot

/// HTTP'nin kendi sözcük dağarcığı. Uygulamaya özel bir şey değil.
nonisolated enum HTTPMethod: String, Sendable {
    case get = "GET"
    case post = "POST"
    case put = "PUT"
    case delete = "DELETE"
}

// MARK: - Uç nokta

/// Tek bir isteğin **tarifi**. Davranışı yok, veri.
///
/// Faz 6'nın ana fikri bu ayrımda: eskiden `LiveQuoteService.randomQuote()` dört
/// işi birden yapıyordu — URL kur, ağa çık, durum kodunu kontrol et, JSON'u çöz.
/// `LiveAirQualityService` de aynı dördünü baştan yapıyordu. Tekrarın kaynağı
/// "ne isteneceği" ile "nasıl isteneceği"nin aynı fonksiyonda olmasıydı.
///
///     Endpoint   → ne isteneceği        (bu dosya)
///     APIClient  → nasıl isteneceği     (APIClient.swift)
///     Service    → domain'e çevrilmesi  (QuoteService.swift)
///
/// ## Generic parametre ne taşıyor
///
/// `Response` bir **tip etiketi**: `Endpoint<Quote>` derleyiciye "bu isteğin sonucu
/// `Quote`'tur" diyor. Kazancı `APIClient.send`'in imzasında görünüyor — dönüş tipi
/// çağrı yerinde kendiliğinden doğru geliyor, `as?` yok:
///
///     let quote = try await client.send(.randomQuote)          // Quote
///     let air   = try await client.send(.airQuality(...))      // [AirQualityPoint]
///
/// `Endpoint<Quote>` ile `Endpoint<[AirQualityPoint]>` farklı tipler; birini
/// diğerinin beklendiği yere geçiremezsin.
///
/// ## `decode` neden closure
///
/// En bariz tasarım `Response: Decodable` kısıtı koyup çözmeyi `APIClient`'a
/// yaptırmaktı. Closure'ı tercih ettik çünkü **çözme biçimi endpoint'in bilgisi**:
///
///     Quote           → düz decode
///     AirQuality      → decode + `makePoints()` dönüşümü (paralel diziler → domain)
///
/// `Decodable` kısıtıyla ikincisi mümkün olmazdı, dönüşümü servise geri koymak
/// gerekirdi. Bu hâliyle `APIClient` JSON diye bir şey olduğunu bile bilmiyor.
///
/// Bedeli: closure yüzünden `Endpoint` `Equatable` olamaz. Testte endpoint'leri
/// değil, ürettikleri `URLRequest`'i karşılaştırıyoruz — zaten doğrusu o.
nonisolated struct Endpoint<Response: Sendable>: Sendable {

    let method: HTTPMethod

    /// Sadece şema + host: `https://dummyjson.com`. Yol `path`'te.
    ///
    /// Tek backend'i olan bir uygulamada `baseURL` `APIClient`'ta dururdu
    /// (staging/prod arasında geçmek için). Burada iki alakasız üçüncü parti API
    /// var — uç noktanın kendi host'unu taşıması daha dürüst.
    let baseURL: URL

    /// Baş taksimli: `/quotes/random`.
    let path: String

    let query: [URLQueryItem]

    let decode: @Sendable (Data) throws -> Response

    init(
        method: HTTPMethod = .get,
        baseURL: URL,
        path: String,
        query: [URLQueryItem] = [],
        decode: @escaping @Sendable (Data) throws -> Response
    ) {
        self.method = method
        self.baseURL = baseURL
        self.path = path
        self.query = query
        self.decode = decode
    }

    // MARK: İstek kurma

    /// Tarifi çalıştırılabilir bir `URLRequest`'e çevirir.
    ///
    /// Sorgu parametrelerini metinle birleştirmek (`"?latitude=\(lat)&..."`) iki
    /// nedenle yanlış olurdu: kaçış karakterlerini kendin düşünmen gerekir, ve bir
    /// parametre eklerken `&` unutmak kolay. `URLComponents` ikisini de halleder.
    ///
    /// (iOS 16'dan beri `URL.appending(path:)` / `appending(queryItems:)` de var ve
    /// daha kısa; `URLComponents` burada tercih edildi çünkü `path`'i host'un
    /// üstüne yazarken davranışı belirsizlik bırakmıyor.)
    func makeRequest() -> URLRequest {
        // `baseURL` bizim sabitimiz, `URLComponents`'a çevrilemeyecek bir hâli yok.
        var components = URLComponents(url: baseURL, resolvingAgainstBaseURL: false)!
        components.path = path

        // Boş dizi atamak URL'in sonuna yalnız bir `?` bırakır. `nil` bırakmak doğrusu.
        components.queryItems = query.isEmpty ? nil : query

        var request = URLRequest(url: components.url!)
        request.httpMethod = method.rawValue
        return request
    }
}
