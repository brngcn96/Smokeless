//
//  NetworkError+Message.swift
//  Smokeless
//

import Foundation

/// Ağ hatalarının kullanıcıya gösterilen karşılığı.
///
/// **Neden `NetworkError`'ın kendi dosyasında değil:** o tip
/// `Core/Networking/Client/` içinde, yani ileride ayrı bir modüle bölünebilecek,
/// hiçbir feature ve hiçbir arayüz tanımayan katmanda duruyor. Oraya
/// `LocalizedStringResource` koymak, transport katmanını yerelleştirmeye bağımlı
/// yapardı — Faz 9'da SPM'e bölerken bedelini ödediğimiz cinsten bir bağ.
///
/// Ölçüt Faz 7'dekiyle aynı: metni kim okuyacak? Kullanıcı okuyacaksa
/// yerelleştir — ve yerelleştirilen şeyler arayüz katmanına aittir.
extension NetworkError {

    var message: LocalizedStringResource {
        switch self {
        case .offline:
            "İnternet bağlantısı yok."
        case .timedOut:
            "Sunucu zamanında yanıt vermedi."
        case .tlsFailure:
            "Güvenli bağlantı kurulamadı. Kurumsal ağ, VPN veya güvenlik duvarı araya giriyor olabilir."
        case .badStatus(let code):
            // Eskiden iki ayrı metin vardı ("Sunucu…" / "Hava kalitesi servisi…").
            // Tek metinde birleştiler; bir özelliğe özel ifade gerekirse o feature
            // kendi eşlemesini yazar — bu extension varsayılan olarak kalır.
            "Sunucu yanıt vermedi (\(code))."
        case .decodingFailed:
            "Yanıt beklenen biçimde değil."
        case .cancelled:
            // Pratikte ekrana çıkmıyor: `MotivationStore` iptali hata saymıyor.
            // Yine de eksiksiz olsun diye duruyor.
            "İstek iptal edildi."
        case .unknown:
            "Bilinmeyen bir hata oluştu."
        }
    }
}
