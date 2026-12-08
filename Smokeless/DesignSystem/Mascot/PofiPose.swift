//
//  PofiPose.swift
//  Smokeless
//

import Foundation
import CoreGraphics

/// Pofi'nin duygusu: Figma › Mascot / Pofi › `Mood=`.
nonisolated enum PofiMood: CaseIterable, Sendable {
    /// Varsayılan: gözler açık, gülümsüyor.
    case happy
    /// Yeni kilometre taşı: kollar havada, gözler "^^", ağız açık, yıldızlar.
    case celebrate
    /// İstek kaydından hemen sonra: gözler kapalı, sakin nefes.
    case calm
    /// "İçtim"den sonra: kaşlar yumuşak, elleri kalbinde. Yargılamaz, yanında durur.
    case support
}

nonisolated extension PofiMood {
    /// Pofi'nin veriye tepkisi. Saf kural: tarih ve son kayıt dışarıdan gelir.
    ///
    /// Öncelik sırası:
    /// 1. Yeni bir kilometre taşı → Celebrate (kutlama her şeyin önünde).
    /// 2. Bugünün son kaydı "İçtim" → Support. Bir sonraki "Direndim"e ya da ertesi güne
    ///    kadar sürer; utandırma yok, ceza yok.
    /// 3. Son kayıt "Direndim" ve üstünden `calmWindow` geçmedi → Calm (istekten
    ///    yeni çıktın, birlikte nefes).
    /// 4. Diğer her durum (bugün kayıt yok ya da direndin) → Happy.
    static func current(
        hasNewMilestone: Bool,
        latestLog: RecentLog?,
        now: Date,
        calendar: Calendar = .current
    ) -> PofiMood {
        if hasNewMilestone { return .celebrate }
        guard let latestLog, calendar.isDate(latestLog.date, inSameDayAs: now) else { return .happy }
        if !latestLog.resisted { return .support }
        if now.timeIntervalSince(latestLog.date) < calmWindow { return .calm }
        return .happy
    }

    /// "Hemen sonra" kaç dakika: 10.
    static let calmWindow: TimeInterval = 10 * 60

    /// Kuralın bir kayıttan istediği iki şey; `CravingLog`'a bağlı kalmasın diye ayrı.
    struct RecentLog: Equatable, Sendable {
        var date: Date
        var resisted: Bool
    }
}

/// Bir nefes anında Pofi'nin bütün değişen değerleri. Sayılar Figma'daki
/// `Breath=Exhale / Filling / Inhale` varyantlarından (160 pt'lik çizim alanında).
///
/// Görünüm (`Pofi`) bu değerleri yalnızca çizer; hangi fazda hangi pozun olduğu ve
/// sayıların kendisi burada, testli.
nonisolated struct PofiPose: Equatable, Sendable {
    /// Soluk borusundan inen ya da loblara dağılan bir hava kabarcığı.
    struct Bubble: Equatable, Sendable {
        var x: CGFloat
        var y: CGFloat
        var radius: CGFloat
        var opacity: Double
    }

    /// Loblar ve yüz, ayakların hizasından (y = 136) büyür: genişlik / yükseklik.
    var bodyScale: CGSize
    /// Gırtlak ve soluk borusu yukarı uzar (negatif = yukarı).
    var tracheaOffset: CGFloat
    /// Gölge yalnızca yana genişler.
    var shadowScale: CGFloat
    /// Yanaklar kendi merkezinden büyür ve pembeleşir.
    var cheekScale: CGFloat
    var cheekOpacity: Double
    /// Lobdaki parlama: şişince tam parlak.
    var shineOpacity: Double
    /// Lobları üstten dolduran açık renkli hava, yüksekliği (lobun tepesinden aşağı).
    var airHeight: CGFloat
    var airOpacity: Double
    /// Duygunun ağzı (gülümseme vb.) yalnızca nefes verilmişken görünür.
    var moodMouthOpacity: Double
    /// Nefes alırken ağız küçük bir "o" olur: yarıçaplar ve dil.
    var breathMouth: CGSize
    var breathMouthY: CGFloat
    var breathTongue: CGSize
    var breathTongueY: CGFloat
    var breathMouthOpacity: Double
    var bubbles: [Bubble]

    static let exhale = PofiPose(
        bodyScale: CGSize(width: 1, height: 1),
        tracheaOffset: 0,
        shadowScale: 1,
        cheekScale: 1,
        cheekOpacity: 0.45,
        shineOpacity: 0.8,
        airHeight: 1,
        airOpacity: 0,
        moodMouthOpacity: 1,
        breathMouth: CGSize(width: 1, height: 1),
        breathMouthY: 98,
        breathTongue: CGSize(width: 0.6, height: 0.4),
        breathTongueY: 99,
        breathMouthOpacity: 0,
        bubbles: [
            Bubble(x: 80, y: 6, radius: 2.6, opacity: 0),
            Bubble(x: 80, y: 2, radius: 2.3, opacity: 0),
            Bubble(x: 80, y: -2, radius: 2, opacity: 0),
        ]
    )

    static let filling = PofiPose(
        bodyScale: CGSize(width: 1.036, height: 1.048),
        tracheaOffset: -4.8,
        shadowScale: 1.048,
        cheekScale: 1.1,
        cheekOpacity: 0.5,
        shineOpacity: 0.8,
        airHeight: 54,
        airOpacity: 1,
        moodMouthOpacity: 0,
        breathMouth: CGSize(width: 3.4, height: 4.6),
        breathMouthY: 99,
        breathTongue: CGSize(width: 2.4, height: 1.5),
        breathTongueY: 101.9,
        breathMouthOpacity: 1,
        bubbles: [
            Bubble(x: 80, y: 41, radius: 3, opacity: 0.95),
            Bubble(x: 80, y: 31, radius: 2.6, opacity: 0.95),
            Bubble(x: 80, y: 21, radius: 2.2, opacity: 0.95),
        ]
    )

    /// Figma'daki kural: genişlik %12, yükseklik %9,6, yanaklar %30.
    static let inhale = PofiPose(
        bodyScale: CGSize(width: 1.12, height: 1.096),
        tracheaOffset: -9,
        shadowScale: 1.108,
        cheekScale: 1.3,
        cheekOpacity: 0.58,
        shineOpacity: 1,
        airHeight: 116,
        airOpacity: 1,
        moodMouthOpacity: 0,
        breathMouth: CGSize(width: 4.3, height: 4.7),
        breathMouthY: 99,
        breathTongue: CGSize(width: 2.9, height: 1.7),
        breathTongueY: 101.8,
        breathMouthOpacity: 1,
        bubbles: [
            Bubble(x: 66, y: 72, radius: 2, opacity: 0),
            Bubble(x: 94, y: 72, radius: 2, opacity: 0),
            Bubble(x: 80, y: 56, radius: 2, opacity: 0),
        ]
    )

    /// Bir faza girerken varılacak poz. Bekle ve Tut fazlarında poz değişmez; o
    /// fazların süresi yalnızca bekleme.
    static func pose(for phase: BreathPhase) -> PofiPose {
        switch phase {
        case .rest, .exhale: .exhale
        case .filling: .filling
        case .inhale, .hold: .inhale
        }
    }
}
