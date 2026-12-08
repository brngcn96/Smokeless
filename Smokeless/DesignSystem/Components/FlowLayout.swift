//
//  FlowLayout.swift
//  Smokeless
//

import SwiftUI

/// Öğeleri soldan sağa dizer, satır dolunca alta geçer (Figma'da auto layout "Wrap").
/// Tetikleyici chip'leri bununla diziliyor.
///
/// ```swift
/// FlowLayout(spacing: 8) {
///     ForEach(CravingTrigger.allCases) { Chip(…) }
/// }
/// ```
///
/// `Layout` protokolü iki soru sorar: "bu kadar yer önerilirse ne kadar yer
/// istersin?" (`sizeThatFits`) ve "şu dikdörtgende çocukları nereye koyarsın?"
/// (`placeSubviews`). İkisi de aynı satır hesabını kullanıyor (`rows`).
struct FlowLayout: Layout {
    var spacing: CGFloat = DS.Space.xs
    var lineSpacing: CGFloat = DS.Space.xs

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout Void) -> CGSize {
        let maxWidth = proposal.width ?? .infinity
        let rows = FlowRows(sizes: measure(subviews, maxWidth: maxWidth), maxWidth: maxWidth,
                            spacing: spacing, lineSpacing: lineSpacing)
        return rows.size
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout Void) {
        let sizes = measure(subviews, maxWidth: bounds.width)
        let rows = FlowRows(sizes: sizes, maxWidth: bounds.width,
                            spacing: spacing, lineSpacing: lineSpacing)
        for (index, origin) in rows.origins.enumerated() {
            subviews[index].place(
                at: CGPoint(x: bounds.minX + origin.x, y: bounds.minY + origin.y),
                proposal: ProposedViewSize(sizes[index])
            )
        }
    }

    /// Her çocuğa önce "ne kadar istersen" diye sorar; satırdan genişse (en büyük
    /// Dynamic Type'ta uzun bir chip) satır genişliğini önerip yeniden ölçer.
    /// Böylece çocuk yazısını alta sarar, düzen ekrandan taşmaz.
    private func measure(_ subviews: Subviews, maxWidth: CGFloat) -> [CGSize] {
        subviews.map { subview in
            let ideal = subview.sizeThatFits(.unspecified)
            guard ideal.width > maxWidth else { return ideal }
            return subview.sizeThatFits(ProposedViewSize(width: maxWidth, height: nil))
        }
    }
}

/// Satır hesabı: saf, görünümsüz, testli (`ComponentTests`).
nonisolated struct FlowRows: Equatable {
    /// Her öğenin sol üst köşesi.
    let origins: [CGPoint]
    /// Toplam kaplanan alan.
    let size: CGSize

    init(sizes: [CGSize], maxWidth: CGFloat, spacing: CGFloat, lineSpacing: CGFloat) {
        var origins: [CGPoint] = []
        var x: CGFloat = 0
        var y: CGFloat = 0
        var rowHeight: CGFloat = 0
        var widest: CGFloat = 0

        for size in sizes {
            // Satırın ilk öğesi değilse ve sığmıyorsa alta geç. İlk öğe hiç sığmasa
            // bile o satırda kalır (yoksa sonsuza kadar alta geçerdi).
            if x > 0, x + size.width > maxWidth {
                x = 0
                y += rowHeight + lineSpacing
                rowHeight = 0
            }
            origins.append(CGPoint(x: x, y: y))
            x += size.width + spacing
            rowHeight = max(rowHeight, size.height)
            widest = max(widest, x - spacing)
        }

        self.origins = origins
        self.size = CGSize(width: widest, height: sizes.isEmpty ? 0 : y + rowHeight)
    }
}

#Preview("Akış düzeni") {
    @Previewable @State var selected = CravingTrigger.coffee
    LightDarkPreview {
        FlowLayout {
            ForEach(CravingTrigger.allCases) { trigger in
                Chip(trigger.title, systemImage: trigger.systemImage, tone: .craving,
                     isSelected: selected == trigger) {
                    selected = trigger
                }
            }
        }
    }
}
