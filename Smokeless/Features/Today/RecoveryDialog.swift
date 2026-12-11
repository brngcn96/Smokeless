//
//  RecoveryDialog.swift
//  Smokeless
//

import SwiftUI
import SwiftData

/// İsli Pofi'nin penceresi (Faz 11 Parça 5): büyük Pofi, o günün mesajı ve iyileşme.
/// `RootView` `.modalDialog` ile gösteriyor; çarpı ve örtü oradan geliyor. Açılınca o anki
/// mesaj "görüldü" sayılıyor, butondaki nabız ve nokta kalkıyor.
struct RecoveryDialog: View {
    @Query(sort: \QuitAttempt.startDate, order: .reverse)
    private var attempts: [QuitAttempt]

    @AppStorage(StorageKey.smokingHistory) private var history = StorageDefault.smokingHistory
    @AppStorage(StorageKey.recoveryMessageSeen) private var seenKey = ""

    /// Mesaj metinlerinin kaynağı. Bugün yerel; Faz 15'te Remote Config (bkz. `RecoveryMessage`).
    @Environment(\.recoveryMessages) private var messages
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    var body: some View {
        TimelineView(.everyMinute) { context in
            content(now: context.date)
        }
        .onAppear(perform: markSeen)
    }

    private func content(now: Date) -> some View {
        let recovery = recovery
        let isHealed = recovery.isHealed(at: now)

        return VStack(spacing: DS.Space.md) {
            // Ekranın yıldızı artık bu: arkası örtülü, nefes alan tek Pofi.
            Pofi(mood: recovery.mood(at: now), size: pofiSize, soot: recovery.soot(at: now))

            VStack(spacing: DS.Space.xs) {
                // Pencere yeni bir taşta kendiliğinden açıldığında "neden şimdi?"nin
                // cevabı (Faz 11 Parça 6). İlk taştan önce yok.
                if let latest = recovery.latestMilestone(at: now) {
                    Text("\(Text(latest.title)) sigarasız")
                        .textCase(.uppercase)
                        .font(.roundedCaption)
                        .foregroundStyle(.accentOnSubtle)
                }
                Text(isHealed ? "Pofi iyileşti!" : "Pofi iyileşiyor")
                    .font(.roundedTitle)
                    .foregroundStyle(.labelPrimary)
                    .accessibilityAddTraits(.isHeader)
                // Metin bir değişken: `Text` onu yeniden yerelleştirmiyor, olduğu gibi
                // basıyor. Yerelleştirme `text(for:)`'da (`String(localized:)`) yapıldı.
                Text(messages.text(for: recovery.message(at: now)))
                    .font(.body)
                    .foregroundStyle(.labelSecondary)
            }
            .multilineTextAlignment(.center)
            .fixedSize(horizontal: false, vertical: true)

            progress(recovery, now: now)
        }
    }

    /// "Rengi %42 geri geldi" çubuğu ve sıradaki taş; VoiceOver'da tek öğe.
    private func progress(_ recovery: LungRecovery, now: Date) -> some View {
        let value = recovery.progress(at: now)
        let next = recovery.nextMilestone(at: now)

        return VStack(alignment: .leading, spacing: DS.Space.xs) {
            HStack(alignment: .firstTextBaseline) {
                Text("İyileşme")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.labelPrimary)
                Spacer(minLength: DS.Space.xs)
                Text(ProgressFraction.clamped(value), format: ProgressFraction.format)
                    .font(.roundedLabel)
                    .monospacedDigit()
                    .foregroundStyle(.accentOnSubtle)
            }
            ProgressBar(value: value)
                .accessibilityHidden(true)
            Group {
                if let next {
                    Text("Sıradaki kilometre taşı: \(next.title)")
                } else {
                    Text("Bütün kilometre taşları tamam")
                }
            }
            .font(.footnote)
            .foregroundStyle(.accentOnSubtle)
        }
        .padding(DS.Layout.cardPadding)
        // Sayaç kartındaki ve kurulumdaki birikim kutusuyla aynı yüzey.
        .background(.accentSubtle, in: .rect(cornerRadius: DS.Radius.md))
        .accessibilityElement(children: .combine)
    }

    /// Büyük yazıda Pofi küçülüyor, yer metne kalıyor.
    private var pofiSize: CGFloat {
        dynamicTypeSize.isAccessibilitySize ? 96 : 150
    }

    /// Deneme yoksa (olmamalı; Bugün ilk açılışta açıyor) iyileşme şu andan başlıyor.
    private var recovery: LungRecovery {
        LungRecovery(history: history, quitDate: attempts.first(where: \.isActive)?.startDate ?? .now)
    }

    private func markSeen() {
        seenKey = recovery.message(at: .now).rawValue
    }
}

#Preview("İsli Pofi penceresi") {
    @Previewable @State var isPresented = true

    Color.bgGrouped
        .ignoresSafeArea()
        .modalDialog(isPresented: $isPresented) {
            RecoveryDialog()
        }
        .modelContainer(SampleData.container)
}
