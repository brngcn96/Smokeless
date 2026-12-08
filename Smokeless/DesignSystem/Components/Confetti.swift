//
//  Confetti.swift
//  Smokeless
//

import SwiftUI

/// Kutlama kartının konfetisi. Parçaların yeri, boyu, açısı ve rengi Figma'daki
/// "Celebration Card"tan (358 pt genişlikte kart). Yatay konum oran olarak tutuluyor ki
/// kart başka genişlikte de dengeli dursun; dikey konum nokta.
nonisolated struct ConfettiPiece: Identifiable, Sendable {
    enum Shape: Sendable { case circle, strip }

    let id: Int
    /// 0…1, kart genişliğine göre.
    let x: Double
    let y: Double
    let size: Double
    let rotation: Double
    let shape: Shape
    /// `chart/1…6` serisinden indeks (1 tabanlı, Figma'daki adla aynı).
    let chart: Int

    static let figma: [ConfettiPiece] = {
        let raw: [(Double, Double, Int, Shape, Double, Double)] = [
            (28, 28, 1, .strip, 10, 20), (300, 36, 2, .circle, 10, 0), (62, 120, 3, .circle, 8, 0),
            (282, 112, 6, .strip, 12, -25), (96, 22, 5, .circle, 6, 0), (250, 18, 4, .strip, 9, 35),
            (318, 168, 1, .circle, 7, 0), (30, 176, 2, .strip, 11, -15), (200, 10, 3, .circle, 5, 0),
            (140, 150, 5, .strip, 7, 45),
        ]
        return raw.enumerated().map { index, item in
            ConfettiPiece(id: index, x: item.0 / 358, y: item.1, size: item.4,
                          rotation: item.5, shape: item.3, chart: item.2)
        }
    }()

    /// Parçalar sırayla fırlıyor. Son parçanın gecikmesi + yay süresi kutlama
    /// bütçesini (`DS.Motion.celebrateMax`, 1,2 sn) aşmamalı — testli.
    static let stagger: TimeInterval = 0.04
    static let flightDuration: TimeInterval = 0.5

    var delay: TimeInterval { Double(id) * Self.stagger }
}

struct Confetti: View {
    /// `false` → parçalar patlama noktasında, görünmez. `true` → yerlerinde.
    let isBursting: Bool
    /// Parçaların fırladığı nokta (Pofi'nin merkezi), kartın üstünden nokta.
    var origin: CGPoint = CGPoint(x: 0.5, y: 84)

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        GeometryReader { proxy in
            ForEach(ConfettiPiece.figma) { piece in
                let target = CGPoint(x: piece.x * proxy.size.width + piece.size / 2,
                                     y: piece.y + piece.size / 2)
                let start = CGPoint(x: origin.x * proxy.size.width, y: origin.y)
                pieceShape(piece)
                    .rotationEffect(.degrees(isBursting ? piece.rotation : piece.rotation - 180))
                    .scaleEffect(isBursting ? 1 : 0.2)
                    .opacity(isBursting ? 1 : 0)
                    .position(isBursting ? target : start)
                    // Reduce Motion'da konfeti yerinde ve durağan: animasyon yok.
                    .animation(
                        reduceMotion ? nil : .bouncy(duration: ConfettiPiece.flightDuration, extraBounce: 0.15)
                            .delay(piece.delay),
                        value: isBursting
                    )
            }
        }
        .accessibilityHidden(true)
        .allowsHitTesting(false)
    }

    @ViewBuilder
    private func pieceShape(_ piece: ConfettiPiece) -> some View {
        let color = Self.color(piece.chart)
        switch piece.shape {
        case .circle:
            Circle().fill(color).frame(width: piece.size, height: piece.size)
        case .strip:
            RoundedRectangle(cornerRadius: 2).fill(color)
                .frame(width: piece.size * 0.55, height: piece.size)
        }
    }

    static func color(_ chart: Int) -> Color {
        switch chart {
        case 1: .chart1
        case 2: .chart2
        case 3: .chart3
        case 4: .chart4
        case 5: .chart5
        default: .chart6
        }
    }
}

#Preview {
    @Previewable @State var burst = false
    Confetti(isBursting: burst)
        .frame(width: 358, height: 220)
        .background(.featureMilestoneSubtle, in: .rect(cornerRadius: DS.Radius.xl))
        .onTapGesture { burst.toggle() }
        .padding()
}
