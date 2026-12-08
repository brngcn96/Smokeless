//
//  BreathPrease.swift
//  Smokeless
//
//  Created by Baran Göcen on 8.12.2026.
//

import Foundation

/// Bir nefesin fazları; motion/breath-cycle (5 sn) böyle bölünüyor.
///
/// Ekranda nefes alan her şey aynı ritimde nefes alır: Pofi (Parça 4), istek
/// anındaki "Benimle nefes al" adımı ve skeleton'ın opaklık nabzı. Süreler tek
/// yerde; biri değişirse hepsi birlikte değişir.
nonisolated enum BreathPhase: CaseIterable, Sendable {
    /// Bekle · 0.8 sn — nefes verilmiş, sakin.
    case rest
    /// Dol · 0.8 sn — hava soluk borusundan girer.
    case filling
    /// Şiş · 0.9 sn — loblar şişer.
    case inhale
    /// Tut · 0.5 sn.
    case hold
    /// Ver · 2.0 sn — en uzun faz; nefesi yavaş vermek sakinleştirir.
    case exhale

    var duration: TimeInterval {
        switch self {
        case .rest: 0.8
        case .filling: 0.8
        case .inhale: 0.9
        case .hold: 0.5
        case .exhale: 2.0
        }
    }
}
