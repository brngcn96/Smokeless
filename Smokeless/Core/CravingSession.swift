//
//  CravingSession.swift
//  Smokeless
//

import Foundation

/// "İstek geldi" akışının saf kuralları: nefes adımı, şiddete göre Pofi'nin yüzü ve
/// kayıttan sonraki tepki. Testli (`CravingSessionTests`).

/// "Benimle nefes al": uygulamanın ortak ritmiyle (`BreathPhase`, 5 sn) üç nefes.
nonisolated enum BreathingSession {
    static let cycles = 3

    /// Sırayla gezilecek adımlar: (kaçıncı nefes, faz).
    static var steps: [(cycle: Int, phase: BreathPhase)] {
        (1...cycles).flatMap { cycle in BreathPhase.allCases.map { (cycle, $0) } }
    }

    static var totalDuration: TimeInterval {
        steps.reduce(0) { $0 + $1.phase.duration }
    }
}

nonisolated extension BreathPhase {
    /// Nefes adımında ekranda yazan yönerge. Bekle'de bir öncekinin sonu sürüyor.
    var instruction: LocalizedStringResource {
        switch self {
        case .rest: "Hazır ol"
        case .filling, .inhale: "Nefes al"
        case .hold: "Tut"
        case .exhale: "Yavaşça ver"
        }
    }
}

nonisolated extension PofiMood {
    /// Formdaki şiddete göre Pofi'nin yüzü: hafifte gülümser, ortada sakin (birlikte
    /// nefes), güçlüde elleri kalbinde. Kızmaz, korkmaz; yargılamaz.
    static func forIntensity(_ intensity: Int) -> PofiMood {
        switch intensity {
        case ...3: .happy
        case 4...7: .calm
        default: .support
        }
    }
}

/// Kayıttan sonra gösterilen tepki.
nonisolated struct CravingOutcome: Equatable, Sendable {
    let resisted: Bool

    var mood: PofiMood { resisted ? .celebrate : .support }

    var title: LocalizedStringResource {
        resisted ? "+1 direnç" : "Kaydettin"
    }

    /// "İçtim"de utandırma, ceza, kırmızı yok; Figma'daki dil.
    var message: LocalizedStringResource {
        resisted
            ? "Bir isteği daha geride bıraktın. Her biri bir sonrakini kolaylaştırır."
            : "Olur böyle. Bir sonrakinde birlikteyiz."
    }
}
