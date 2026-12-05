//
//  QuoteService.swift
//  Smokeless
//

import Foundation

// MARK: - Sözleşme

/// Söz getiren tipin protocol'ü.
///
/// **Neden protokol:** `MotivationStore` gerçek ağa değil, bu protocol'e bağımlı.
/// Testte sahte bir uygulama verip ağa hiç çıkmadan tüm durumları
/// (başarı, hata, yavaş yanıt) deneyebiliyoruz. `QuitCalculator`'da `now`'ı
/// parametre yapmakla aynı fikir: **bağımlılığı dışarıdan al.**
///
/// **Faz 6'da neden korundu:** store'u doğrudan `APIClient`'a bağlamak cazipti —
/// bir katman eksilirdi. Ama store'un ihtiyacı `randomQuote()`; `send<R>(_:)`'in
/// tamamı değil. Dar sözleşme (ISP) sayesinde katmanın altı baştan yazıldığı hâlde
/// `MotivationStore`, `PreviewQuoteService` ve tüm store testleri **hiç değişmedi**.
nonisolated protocol QuoteService: Sendable {
    func randomQuote() async throws(NetworkError) -> Quote
}

// MARK: - Live implementation

/// Artık sadece bir adaptör: endpoint'i seçer, client'a verir.
///
/// Öncesinde bu tip 45 satırdı ve dört iş yapıyordu — URL kurma, ağa çıkma, durum
/// kodu kontrolü, JSON çözme. Dördü de artık `Endpoint` ve `APIClient` arasında
/// paylaşılıyor; burada sadece "hangi endpoint, hangi domain tipi" kaldı.
nonisolated struct LiveQuoteService: QuoteService {

    private let client: APIClient

    init(client: APIClient = .live) {
        self.client = client
    }

    func randomQuote() async throws(NetworkError) -> Quote {
        try await client.send(.randomQuote)
    }
}

// MARK: - Endpoint

/// `Response == Quote` kısıtı sayesinde `randomQuote` yalnızca `Quote` dönen
/// endpoint'lerde görünüyor; `Endpoint<[AirQualityPoint]>.randomQuote` diye bir şey yok.
///
/// `client.send(.randomQuote)` yazabilmemizin sebebi *implicit member expression*:
/// `send`'in parametresi `Endpoint<Response>`, derleyici `.randomQuote`'u statik
/// üyeler arasında bulup `Response`'u `Quote` olarak bağlıyor. SwiftUI'da `.leading`
/// yazabilmenle aynı mekanizma.
nonisolated extension Endpoint where Response == Quote {

    static var randomQuote: Self {
        Endpoint(
            baseURL: URL(string: "https://dummyjson.com")!,
            path: "/quotes/random"
        ) { data in
            // `JSONDecoder` her çağrıda yeniden kuruluyor. Paylaşılan bir örnek
            // tutmak cazip ama `JSONDecoder` `Sendable` değil; `@Sendable` closure
            // içinde yakalamak Swift 6'da derlenmez. İki endpointlı bir uygulamada
            // kurulum maliyeti ölçülebilir bir şey değil.
            try JSONDecoder().decode(Quote.self, from: data)
        }
    }
}
