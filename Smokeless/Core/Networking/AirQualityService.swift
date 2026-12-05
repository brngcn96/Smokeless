//
//  AirQualityService.swift
//  Smokeless
//

import Foundation

// MARK: - Protocol

/// Hava kalitesi getiren tipin protocol'ü. `QuoteService` ile aynı desen:
/// `AirQualityStore` gerçek ağa değil buna bağımlı olacak.
nonisolated protocol AirQualityService: Sendable {
    func hourlyReport(latitude: Double, longitude: Double) async throws(NetworkError) -> [AirQualityPoint]
}

// MARK: - Wire format

/// Open-Meteo yanıtının **olduğu gibi** karşılığı. Domain modeli değil.
///
/// Gerçek yanıt şöyle:
///
///     {
///       "utc_offset_seconds": 10800,
///       "hourly": {
///         "time":         ["2026-09-03T00:00", "2026-09-03T01:00", ...],
///         "pm2_5":        [11.9, 11.3, ...],
///         "european_aqi": [34, 33, ...]
///       }
///     }
///
/// Üç **paralel dizi**: `time[3]`, `pm2_5[3]` ve `european_aqi[3]` aynı saate ait.
/// Bu alignment yazılı bir kontrat değil, API'nin sessiz varsayımı — ve bizim
/// domain modelimize çevirirken güvenmemiz gereken tek şey.
///
/// Değerler `Optional` çünkü Open-Meteo bazı konum ve saatlerde `null` dönebiliyor.
/// Bu belirsizlik **burada kalacak**, `AirQualityPoint`'e sızmayacak.
///
/// Bu tip Faz 6 refactor'ında **yerinde kaldı**: yaptığı iş wire→domain çevirisi,
/// ağ kodu değil. Taşınan şey onu *çağıran* yerdi — artık `Endpoint`'in `decode`
/// closure'ı çağırıyor.
nonisolated struct AirQualityWire: Decodable, Sendable {

    let utcOffsetSeconds: Int
    let hourly: Hourly

    enum CodingKeys: String, CodingKey {
        case utcOffsetSeconds = "utc_offset_seconds"
        case hourly
    }

    struct Hourly: Decodable, Sendable {
        let time: [String]
        let pm25: [Double?]
        let aqi: [Int?]

        // `Quote`'daki gibi açık `CodingKeys`. `.convertFromSnakeCase` de işe
        // yarardı ama "pm2_5" gibi rakam içeren adlarda ne üreteceği tahmine
        // kalıyor; açık yazmak okunur ve kırılmaz.
        enum CodingKeys: String, CodingKey {
            case time
            case pm25 = "pm2_5"
            case aqi = "european_aqi"
        }
    }

    // MARK: Dönüşüm

    /// `"2026-09-03T00:00"` biçimini çözen parser.
    ///
    /// Üç şeye dikkat:
    ///
    /// 1. **`JSONDecoder.dateDecodingStrategy = .iso8601` burada çalışmaz.** O
    ///    strateji saniye ve saat dilimi eki bekliyor (`...T00:00:00Z`); bizim
    ///    metinde ikisi de yok. Bu yüzden `time`'ı `[String]` olarak alıp elle
    ///    çözüyoruz.
    ///
    /// 2. **`Locale(identifier: "en_US_POSIX")` şart.** Sabit biçimli tarih
    ///    parse ederken cihazın yereli devreye girerse — farklı takvim, farklı
    ///    rakamlar — parsing sessizce başarısız olur. Faz 7'de her şeyi
    ///    yerelleştirdik; burası tam tersine **yerelleştirilmemesi gereken** yer,
    ///    çünkü bu metin makineden geliyor, kullanıcıdan değil.
    ///
    /// 3. Saat dilimi `utc_offset_seconds`'tan geliyor: `timezone=auto` dediğimiz
    ///    için damgalar ölçüm yerinin yerel saatinde.
    static func makeDateParser(utcOffsetSeconds: Int) -> DateFormatter {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.dateFormat = "yyyy-MM-dd'T'HH:mm"
        formatter.timeZone = TimeZone(secondsFromGMT: utcOffsetSeconds)
        return formatter
    }

    /// Wire format'ı domain modeline çevirir.
    ///
    /// Eksik ölçümler eleniyor; dönen dizide `Optional` yok.
    func makePoints() throws(NetworkError) -> [AirQualityPoint] {

        // Alignment kararı: diziler eşit uzunlukta değilse **hata atıyoruz**,
        // kısa olana göre kesmiyoruz.
        //
        // Sebep: bu API'de `time[i]`, `pm2_5[i]` ve `european_aqi[i]`'nin aynı saate
        // ait olması yazılı olmayan bir sözleşme. Uzunluklar tutmuyorsa o kontrat
        // çoktan bozulmuş demektir ve **hiçbir** eşleşmeye güvenemeyiz — elimizdeki
        // eksik veri değil, yanlış veri olur. Kullanıcıya hatalı bir hava kalitesi
        // göstermektense kart hata durumunda kalsın.
        //
        // Tek tek eksik değerler (aşağıdaki `nil`'ler) bundan farklı: orada hizalama
        // sağlam, sadece o saatin ölçümü yok. Onları elemek güvenli.
        guard
            hourly.time.count == hourly.pm25.count,
            hourly.time.count == hourly.aqi.count
        else {
            throw .decodingFailed
        }

        // Parser bir kez kuruluyor: `DateFormatter` yaratmak pahalı, döngü
        // içinde olsaydı 24 kez kurulurdu.
        let parser = Self.makeDateParser(utcOffsetSeconds: utcOffsetSeconds)

        return hourly.time.indices.compactMap { index in
            // Üçünden biri bile eksikse o saati hiç üretmiyoruz — `compactMap`
            // `nil` dönenleri eliyor. Belirsizliği burada, sınırda kapatıyoruz;
            // `AirQualityPoint`'e optional sızmıyor.
            guard
                let date = parser.date(from: hourly.time[index]),
                let pm25 = hourly.pm25[index],
                let aqi = hourly.aqi[index]
            else {
                return nil
            }

            return AirQualityPoint(date: date, pm25: pm25, aqi: aqi)
        }
    }
}

// MARK: - Live implementation

nonisolated struct LiveAirQualityService: AirQualityService {

    private let client: APIClient

    init(client: APIClient = .live) {
        self.client = client
    }

    func hourlyReport(latitude: Double, longitude: Double) async throws(NetworkError) -> [AirQualityPoint] {
        try await client.send(.airQuality(latitude: latitude, longitude: longitude))
    }
}

// MARK: - Endpoint

nonisolated extension Endpoint where Response == [AirQualityPoint] {

    static func airQuality(latitude: Double, longitude: Double) -> Self {
        Endpoint(
            baseURL: URL(string: "https://air-quality-api.open-meteo.com")!,
            path: "/v1/air-quality",

            // ⚠️ Sayıları `"\(latitude)"` ile yazıyoruz, `.formatted()` ile **değil**.
            //
            // `.formatted()` cihazın yereline göre biçimlendirir; Türkçe yerelde
            // ondalık ayracı virgüldür ve URL'e `latitude=41,01` yazardı — sunucu
            // bunu reddeder. Swift'in varsayılan `Double` interpolasyonu her zaman
            // nokta kullanıyor.
            //
            // Faz 7 boyunca her metni yerelleştirdik; burası tersine,
            // **yerelleştirmenin hata olduğu** yer. Ölçüt hep aynı: metni kim
            // okuyacak? Kullanıcıysa yerelleştir, makineyse asla. SF Symbol adlarını
            // `String` bırakmamızla ve marka adına `verbatim:` koymamızla aynı kural.
            query: [
                URLQueryItem(name: "latitude", value: "\(latitude)"),
                URLQueryItem(name: "longitude", value: "\(longitude)"),
                URLQueryItem(name: "hourly", value: "pm2_5,european_aqi"),
                URLQueryItem(name: "timezone", value: "auto"),
                URLQueryItem(name: "forecast_days", value: "1")
            ]
        ) { data in
            // İki adım tek closure'da: çöz, sonra domain'e çevir. `APIClient`'ın
            // ikincisinden haberi yok — `decode`'un closure olmasının sebebi tam
            // olarak bu. `Response: Decodable` kısıtı olsaydı `makePoints()`
            // çağrısı servise geri dönerdi.
            try JSONDecoder().decode(AirQualityWire.self, from: data).makePoints()
        }
    }
}

// MARK: - Test/preview fake'i

/// Sabit cevap veren fake service. `PreviewQuoteService` ile aynı rol.
nonisolated struct PreviewAirQualityService: AirQualityService {
    let result: Result<[AirQualityPoint], NetworkError>

    func hourlyReport(latitude: Double, longitude: Double) async throws(NetworkError) -> [AirQualityPoint] {
        try result.get()
    }
}
