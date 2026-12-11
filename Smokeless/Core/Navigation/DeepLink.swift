//
//  Deeplink.swift
//  Smokeless
//
//  Created by Baran Göcen on 5.12.2026.
//


import Foundation

/// Uygulamanın dışından gelen bir "şu ekranı aç" isteği.
///
/// Bildirime dokunmak, widget'a dokunmak ya da Safari'ye `smokeless://milestones`
/// yazmak: kaynağı ne olursa olsun önce bu tipe çevriliyor, router yalnızca bunu
/// tanıyor. Tek giriş kapısı, ve kapıdan geçemeyen adres (bilinmeyen ekran, başka
/// şema) sessizce `nil` oluyor.
///
/// `rawValue` adresin host kısmı: `smokeless://air-quality` → `.airQuality`.
nonisolated enum DeepLink: String, CaseIterable, Sendable {
    case milestones
    /// İsli Pofi'nin penceresi (Faz 11 Parça 6): kilometre taşı bildirimi bunu açıyor.
    case recovery
    case airQuality = "air-quality"
    case logCraving = "log"
    case journal

    static let scheme = "smokeless"

    /// Adresi çözer. Şema ve host büyük/küçük harfe duyarsız: URL standardında da
    /// öyle, ve kullanıcının elle yazdığı `Smokeless://Milestones` de açılmalı.
    init?(url: URL) {
        guard url.scheme?.lowercased() == Self.scheme,
              let host = url.host()?.lowercased()
        else { return nil }
        self.init(rawValue: host)
    }

    /// Bağlantının adresi. Bildirime ve widget'a bu konuyor.
    var url: URL {
        var components = URLComponents()
        components.scheme = Self.scheme
        components.host = rawValue
        // Şema ve host'tan kurulan bir adres her zaman geçerli.
        return components.url!
    }
}
