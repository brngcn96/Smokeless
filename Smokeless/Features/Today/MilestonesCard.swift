//
//  MilestonesCard.swift
//  Smokeless
//

import SwiftUI

/// Bugün'deki kilometre taşları kartı: son geçilen, sıradaki ve ondan sonraki taş.
/// Figma › Examples › Bugün (Milestones card) ve Components › Milestone Row.
struct MilestonesCard<Destination: View>: View {
    let elapsed: TimeInterval
    /// "Tümü" bağlantısı. Kart navigasyonu bilmiyor; parent ne açılacağını veriyor
    /// (router, zoom geçişinin kaynağı…).
    @ViewBuilder let allButton: () -> Destination

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(alignment: .firstTextBaseline, spacing: DS.Space.xs) {
                Text("Kilometre taşları")
                    .font(.headline)
                    .foregroundStyle(.labelPrimary)
                    .accessibilityAddTraits(.isHeader)
                Spacer(minLength: 0)
                allButton()
            }
            .padding(.horizontal, DS.Layout.cardPadding)
            .padding(.top, DS.Layout.cardPadding)
            .padding(.bottom, DS.Space.twoXS)

            ForEach(HealthMilestone.summary(elapsed: elapsed), id: \.milestone) { item in
                MilestoneRow(milestone: item.milestone, state: item.state)
                    .padding(.horizontal, DS.Layout.cardPadding)
                    .padding(.vertical, DS.Space.sm)
            }
        }
        .padding(.bottom, DS.Space.twoXS)
        .frame(maxWidth: .infinity, alignment: .leading)
        .cardSurface()
    }
}

/// Tek kilometre taşı. Hem Bugün kartında hem "Tümü" listesinde.
///
/// Üç hâl, üç görünüm: geçildi (yıldız, onay), sıradaki (saat, ilerleme, kalan süre,
/// "Sıradaki" rozeti), kilitli (gri saat, soluk yazı).
struct MilestoneRow: View {
    let milestone: HealthMilestone
    let state: MilestoneState

    var body: some View {
        HStack(spacing: DS.Space.sm) {
            IconTile(icon, tone: state == .locked ? .neutral : .milestone, size: .medium)

            VStack(alignment: .leading, spacing: DS.Space.threeXS) {
                Text(milestone.title)
                    .font(.headline)
                    .foregroundStyle(state == .locked ? .labelSecondary : .labelPrimary)
                Text(milestone.detail)
                    .font(.subheadline)
                    // Figma kilitlide `labelTertiary` diyor; o zeminde 4.5:1'in çok
                    // altında kalıyor. Soluk görünümü başlığın ve ikonun grisi veriyor.
                    .foregroundStyle(.labelSecondary)
                    .fixedSize(horizontal: false, vertical: true)

                if case let .next(progress, remaining) = state {
                    HStack(spacing: DS.Space.xs) {
                        ProgressBar(value: progress, tone: .milestone)
                        Text("\(Self.remainingText(remaining)) kaldı")
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(.featureMilestoneOnSubtle)
                            .lineLimit(1)
                            .layoutPriority(1)
                    }
                    .padding(.top, DS.Space.twoXS)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)

            trailing
        }
        .accessibilityElement(children: .combine)
        .accessibilityValue(Text(accessibilityState))
    }

    // MARK: Parçalar

    private var icon: String {
        state == .reached ? "star.fill" : "clock.fill"
    }

    @ViewBuilder private var trailing: some View {
        switch state {
        case .reached:
            Image(systemName: "checkmark")
                .font(.body.weight(.semibold))
                .foregroundStyle(.accentDefault)
                .accessibilityHidden(true)
        case .next:
            Badge("Sıradaki", tone: .milestone)
                .accessibilityHidden(true)
        case .locked:
            EmptyView()
        }
    }

    private var accessibilityState: LocalizedStringResource {
        switch state {
        case .reached: "Geçildi"
        case .next: "Sıradaki"
        case .locked: "Henüz değil"
        }
    }

    /// "14 sa", "1 gün 23 sa": iki birim yeter, kısaltılmış.
    ///
    /// Aşağı yuvarlanıyor: varsayılan en yakına yuvarlama 1 gün 23 sa 40 dk'yı
    /// "2 gün 0 sa" yapıyordu; kalan süreyi olduğundan uzun ama tuhaf gösteriyordu.
    nonisolated static func remainingText(_ seconds: TimeInterval, locale: Locale = .autoupdatingCurrent) -> String {
        Duration.seconds(max(seconds, 60)).formatted(
            .units(
                allowed: [.days, .hours, .minutes],
                width: .abbreviated,
                maximumUnitCount: 2,
                fractionalPart: .hide(rounded: .down)
            )
            .locale(locale)
        )
    }
}

#Preview("Kilometre taşları") {
    LightDarkPreview {
        MilestonesCard(elapsed: 3.5 * 86_400) {
            Button("Tümü") {}
                .font(.subheadline)
        }
    }
}
