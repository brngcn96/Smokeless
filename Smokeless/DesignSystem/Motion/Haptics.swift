//
//  Haptics.swift
//  Smokeless
//
//  Created by Baran Göcen on 8.12.2026.
//

import SwiftUI

/// Haptic sözlüğü. Kullanım `.sensoryFeedback(_:trigger:)` ile (iOS 17):
///
/// ```swift
/// Slider(value: $intensity, in: 1...10, step: 1)
///     .sensoryFeedback(.intensityStep, trigger: intensity)
/// ```
///
/// Kural: haptic durumu onaylar, her dokunuşu değil. Basma tepkisi görsel
/// (`PressableButtonStyle`); titreşim yalnızca bir şey olduğunda.
///
/// | An | Haptic |
/// |---|---|
/// | Şiddet adımı, grafikte gezinme, radio seçimi | `.selection` |
/// | Chip seçimi | hafif `.impact` |
/// | "Direndim" kaydı, kilometre taşı kutlaması | `.success` |
/// | "İçtim" kaydı | yok: bilerek sessiz, yargılamayan ton |
/// | Hata | `.error` |
/// | Kayıt silme | orta `.impact` |
extension SensoryFeedback {
    /// Şiddet slider'ında her adım.
    nonisolated static let intensityStep: SensoryFeedback = .selection
    /// Grafikte parmakla gezinirken her yeni değer.
    nonisolated static let chartScrub: SensoryFeedback = .selection
    /// Tetikleyici chip'i seçilince ya da bırakılınca.
    nonisolated static let chipToggle: SensoryFeedback = .impact(weight: .light)
    /// Radio grubunda seçim değişince (`RadioGroup`): picker'daki gibi hafif bir tık.
    nonisolated static let radioSelection: SensoryFeedback = .selection
    /// Yeni bir kilometre taşı kutlanınca.
    nonisolated static let milestone: SensoryFeedback = .success
    /// Günlükten bir kayıt silinince.
    nonisolated static let entryDeleted: SensoryFeedback = .impact(weight: .medium)

    /// Kaydedilen isteğin sonucu: "Direndim" kutlanır, "İçtim" sessiz kalır.
    /// `nil` haptic yok demek; `.sensoryFeedback(trigger:_:)`'in isteğe bağlı
    /// haptic döndüren biçimiyle kullanılır:
    ///
    /// ```swift
    /// .sensoryFeedback(trigger: savedLog) { _, log in
    ///     log.flatMap { .cravingSaved(resisted: $0.resisted) }
    /// }
    /// ```
    nonisolated static func cravingSaved(resisted: Bool) -> SensoryFeedback? {
        resisted ? .success : nil
    }
}
