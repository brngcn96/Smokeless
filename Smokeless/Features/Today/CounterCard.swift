//
//  CounterCard.swift
//  Smokeless
//

import SwiftUI

/// Bugün ekranının kahramanı: sigarasız geçen süre, Pofi ve sıradaki kilometre taşı.
/// Figma › Components › Counter Card.
///
/// Kart veriyi kendisi hesaplamaz; ne göstereceğini parent verir (`elapsed`, `next`…).
/// Böylece önizlemede her durumu elle kurabiliyoruz ve kartın tek işi çizmek.
struct CounterCard: View {
    /// Bırakmadan beri geçen saniye (saniyede bir değişir).
    let elapsed: TimeInterval
    /// İlk açılışta sayaç 0'dan başlasın diye parent bir an `false` verir.
    var countsUp = true
    let mood: PofiMood
    let next: HealthMilestone?
    let progress: Double
    let lastCigarette: Date?

    var body: some View {
        let parts = ElapsedParts(seconds: countsUp ? elapsed : 0)

        VStack(alignment: .leading, spacing: DS.Space.md) {
            // Geniş yazıda sayaç ile Pofi yan yana sığmıyorsa Pofi üste çıkıyor.
            ViewThatFits(in: .horizontal) {
                HStack(spacing: DS.Space.xs) {
                    elapsedText(parts)
                    Spacer(minLength: 0)
                    pofi
                }
                VStack(alignment: .leading, spacing: DS.Space.xs) {
                    pofi
                    elapsedText(parts)
                }
            }

            if let next {
                nextMilestone(next)
            }

            if let lastCigarette {
                Text("Son sigara: \(lastCigarette.formatted(date: .abbreviated, time: .shortened))")
                    .font(.footnote)
                    .foregroundStyle(.accentOnSubtle)
            }
        }
        .padding(DS.Space.lg)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background { background }
    }

    // MARK: Parçalar

    private func elapsedText(_ parts: ElapsedParts) -> some View {
        VStack(alignment: .leading, spacing: DS.Space.threeXS) {
            Text("Sigarasız")
                // Büyük harfe çevirmeyi dile bırakıyoruz: Türkçede "i" → "İ".
                .textCase(.uppercase)
                .font(.roundedCaption)
                .foregroundStyle(.accentOnSubtle)
            Text(parts.daysText())
                .roundedFont(.counter)
                .foregroundStyle(.labelPrimary)
                .numericRoll(Double(parts.days))
                .lineLimit(1)
                .minimumScaleFactor(0.5)
            Text(parts.timeText())
                .font(.roundedTitle3)
                .monospacedDigit()
                .foregroundStyle(.accentOnSubtle)
                .numericRoll(Double(parts.remainder))
                .lineLimit(1)
                .minimumScaleFactor(0.6)
        }
        // Üç satır tek öğe; değer dakika hassasiyetinde (saniyeyi okumak gürültü).
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text("Sigarasız geçen süre"))
        .accessibilityValue(Text(
            Duration.seconds(elapsed).formatted(
                .units(allowed: [.days, .hours, .minutes], width: .wide, maximumUnitCount: 2)
            )
        ))
    }

    private var pofi: some View {
        Pofi(mood: mood, size: Self.pofiSize)
    }

    private func nextTitle(_ next: HealthMilestone) -> some View {
        Text("Sıradaki: \(String(localized: next.title))")
            .font(.subheadline.weight(.semibold))
            .foregroundStyle(.labelPrimary)
            .fixedSize(horizontal: false, vertical: true)
    }

    private var percent: some View {
        Text(ProgressFraction.clamped(progress), format: ProgressFraction.format)
            .font(.roundedLabel)
            .monospacedDigit()
            .foregroundStyle(.accentOnSubtle)
    }

    private func nextMilestone(_ next: HealthMilestone) -> some View {
        VStack(alignment: .leading, spacing: DS.Space.xs) {
            // Büyük yazıda başlık ve yüzde yan yana sığmıyor; başlık "Sıradaki / : 20 /
            // dakika" diye parçalanıyordu. Sığmazsa yüzde alt satıra iniyor.
            ViewThatFits(in: .horizontal) {
                HStack(alignment: .firstTextBaseline) {
                    nextTitle(next)
                    Spacer(minLength: DS.Space.xs)
                    percent
                }
                VStack(alignment: .leading, spacing: DS.Space.twoXS) {
                    nextTitle(next)
                    percent
                }
            }
            ProgressBar(value: progress)
                // Yüzde zaten metin olarak okunuyor; çubuk ikinci kez okumasın.
                .accessibilityHidden(true)
            Text(next.detail)
                .font(.footnote)
                .foregroundStyle(.labelSecondary)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(Self.nextPadding)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(.bgGroupedSecondary, in: .rect(cornerRadius: DS.Radius.md))
        .accessibilityElement(children: .combine)
    }

    /// Zemin: accent'in açık tonu, sağ üstte ve sağ altta taşan iki süs dairesi.
    private var background: some View {
        let shape = RoundedRectangle(cornerRadius: DS.Radius.xl)
        return shape
            .fill(.accentSubtle)
            .overlay(alignment: .topTrailing) {
                Circle()
                    .fill(.accentVivid.opacity(0.16))
                    .frame(width: 180, height: 180)
                    .offset(x: 60, y: -50)
            }
            .overlay(alignment: .bottomTrailing) {
                Circle()
                    .fill(.accentVivid.opacity(0.10))
                    .frame(width: 120, height: 120)
                    .offset(x: 30, y: 60)
            }
            // Daireler kartın dışına taşıyor; kartın biçimiyle kırpılıyorlar.
            .clipShape(shape)
            .elevation(.card)
            .accessibilityHidden(true)
    }

    private static let pofiSize: CGFloat = 104
    /// Figma'da iç kutunun boşluğu 14 (ölçekte yok; köşesiyle eş merkezli kalsın diye).
    private static let nextPadding: CGFloat = 14
}

#Preview("Sayaç kartı") {
    LightDarkPreview {
        CounterCard(
            elapsed: 3 * 86_400 + 4 * 3_600 + 12 * 60 + 8,
            mood: .happy,
            next: HealthMilestone.all[5],
            progress: 0.42,
            lastCigarette: .now.addingTimeInterval(-3 * 86_400)
        )
    }
}

#Preview("Destek, ilk dakikalar") {
    CounterCard(elapsed: 95, mood: .support, next: HealthMilestone.all[0], progress: 0.08, lastCigarette: .now)
        .padding(DS.Layout.screenMargin)
        .background(.bgGrouped)
}
