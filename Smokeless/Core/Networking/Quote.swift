//
//  Quote.swift
//  Smokeless
//

import Foundation

/// Günün motivasyon sözü.
///
/// Dikkat: bu bir `@Model` **değil**, düz bir `struct`. Ağdan gelen veri için
/// SwiftData'ya ihtiyaç yok — SwiftData *kalıcı* veri için. İkisini karıştırmak
/// sık yapılan hata.
nonisolated struct Quote: Codable, Equatable, Sendable, Identifiable {
    let id: Int
    let text: String
    let author: String

    /// API'nin alan adları bizimkilerle birebir aynı değil:
    ///
    ///     {"id": 926, "quote": "...", "author": "Ernest Hemingway"}
    ///
    /// `quote` bize `text` olarak lazım. `CodingKeys` bu eşlemeyi yapıyor —
    /// JSON'un adlandırmasına kodumuzu teslim etmiyoruz.
    private enum CodingKeys: String, CodingKey {
        case id
        case text = "quote"
        case author
    }
}
