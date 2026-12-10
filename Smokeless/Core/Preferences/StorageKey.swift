//
//  StorageKey.swift
//  Smokeless
//

import Foundation

/// `@AppStorage` anahtarlarının tek kaynağı.
///
/// Anahtarları string olarak dağıtmak yerine burada toplamak, Faz 3'te hesaplama
/// motoru aynı değerleri okuyacağı zaman yazım hatası riskini sıfırlıyor.
enum StorageKey {
    // Not: bırakma tarihi burada değil — `QuitAttempt` modelinde yaşıyor.
    // Bu bir tercih değil, geçmişi olan bir olgu.
    static let cigarettesPerDay = "pref.cigarettesPerDay"
    static let cigarettesPerPack = "pref.cigarettesPerPack"
    static let pricePerPack = "pref.pricePerPack"
    static let reminderEnabled = "pref.reminderEnabled"
    static let reminderMinutes = "pref.reminderMinutes"
    static let milestoneNotificationsEnabled = "pref.milestoneNotificationsEnabled"
    /// Ne zamandır içiyordu (`SmokingHistory`'nin ham değeri). İsli Pofi'nin başlangıç
    /// rengi buna bağlı (Faz 11 Parça 5).
    static let smokingHistory = "pref.smokingHistory"
    /// İsli Pofi'nin son açılıp görülen mesajı (`RecoveryMessage`'ın anahtarı). Tercih
    /// değil durum; "ayarları sıfırla" ona dokunmuyor.
    static let recoveryMessageSeen = "state.recoveryMessageSeen"
    /// Son kutlanan kilometre taşı ve hangi bırakma için (`CelebrationRecord`).
    /// Tercih değil durum; "ayarları sıfırla" ona dokunmuyor — bırakma tarihi
    /// değişince kayıt zaten geçersiz kalıyor.
    static let celebratedMilestone = "state.celebratedMilestone"
    /// Tanıtım akışı bitti mi (Faz 11). Tercih değil durum; "ayarları sıfırla" ona
    /// dokunmuyor. Eski sürümden gelen kullanıcıda `OnboardingGate` açıyor.
    static let onboardingCompleted = "state.onboardingCompleted"
    static let cachedQuote = "cache.quote"
    static let cachedQuoteDay = "cache.quoteDay"
}

/// Varsayılan değerler. Hem `@AppStorage` tanımları hem de "sıfırla" işlemi
/// buradan okuyor — tek kaynak.
enum StorageDefault {
    static let cigarettesPerDay = 20
    static let cigarettesPerPack = 20
    static let pricePerPack = 75.0
    static let reminderEnabled = false
    static let reminderMinutes = 20 * 60   // 20:00
    /// Hatırlatıcı gibi kapalı başlıyor: bildirim izni kullanıcı bir anahtarı
    /// açınca isteniyor, uygulama kendiliğinden sormuyor.
    static let milestoneNotificationsEnabled = false
    /// Kurulumda atlanırsa ya da hiç sorulmadıysa (güncellemeyle gelen kullanıcı) orta seçenek.
    static let smokingHistory = SmokingHistory.fiveYears
}
