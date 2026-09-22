//
//  AirQuality.swift
//  Smokeless
//

import Foundation

// MARK: - Domain modeli

/// Tek bir saatin hava kalitesi ölçümü.
///
/// **Bu tip API'nin döndürdüğü şekle göre değil, uygulamanın ihtiyacına göre
/// tasarlandı.** Wire format — paralel diziler, metin hâlindeki zaman
/// damgaları, eksik olabilen değerler — `AirQualityWire` içinde kalıyor ve oradan
/// dışarı çıkmıyor.
///
/// Optional alan olmamasına dikkat et: bir saatin ölçümü eksikse o nokta hiç
/// üretilmiyor. Böylece bu tipi kullanan hiçbir yer "ya `nil` ise" diye
/// düşünmek zorunda değil. Belirsizliği sınırda, dönüşüm anında kapatıyoruz —
/// `QuitCalculator`'ın girdileri `init`'te kırpmasıyla aynı fikir.
nonisolated struct AirQualityPoint: Identifiable, Hashable, Sendable {

    let date: Date

    /// PM2.5 yoğunluğu, µg/m³. Sigara dumanının da ana bileşeni.
    let pm25: Double

    /// Avrupa Hava Kalitesi İndeksi (EAQI).
    let aqi: Int

    /// Zaman damgası doğal kimlik: aynı saat iki kez gelmiyor.
    var id: Date { date }

    var band: AirQualityBand { AirQualityBand(aqi: aqi) }
}

// MARK: - Yorumlama

/// EAQI değerinin karşılık geldiği bant.
///
/// Ham sayı (34) kullanıcıya bir şey ifade etmiyor; "Makul" ediyor. Eşikler
/// Avrupa Çevre Ajansı'nın tanımı.
///
/// **`import SwiftUI` yok** — bu katman renk bilmiyor. Bandın hangi renkle
/// çizileceği view'ın kararı, tıpkı `CravingTrigger`'ın rengi bilmemesi gibi.
nonisolated enum AirQualityBand: CaseIterable, Sendable {
    case good
    case fair
    case moderate
    case poor
    case veryPoor
    case extremelyPoor

    init(aqi: Int) {
        switch aqi {
        case ..<20: self = .good
        case ..<40: self = .fair
        case ..<60: self = .moderate
        case ..<80: self = .poor
        case ..<100: self = .veryPoor
        default: self = .extremelyPoor
        }
    }

    /// Faz 7'den ders: ekranda görünen metin `String` değil.
    var title: LocalizedStringResource {
        switch self {
        case .good: "İyi"
        case .fair: "Makul"
        case .moderate: "Orta"
        case .poor: "Kötü"
        case .veryPoor: "Çok kötü"
        case .extremelyPoor: "Aşırı kötü"
        }
    }
}

// MARK: - Seçim

extension [AirQualityPoint] {

    /// Verilen ana ait ölçüm: `now`'u geçmeyen en yeni nokta.
    ///
    /// API `forecast_days=1` ile günün **24 saatini** döndürüyor, gelecek saatler
    /// dahil. "Şu anki hava kalitesi" göstereceksek aradan doğru olanı seçmeliyiz.
    ///
    /// Dizinin sıralı geldiğini **varsaymıyoruz** — `last { }` sıralı olmasına
    /// bel bağlardı. Sıralama API'nin sessiz bir vaadi, ona güvenmek yerine
    /// `max(by:)` ile açıkça arıyoruz.
    func current(at now: Date) -> AirQualityPoint? {
        filter { $0.date <= now }.max { $0.date < $1.date }
    }
}

