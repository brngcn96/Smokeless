//
//  InsightsView.swift
//  Smokeless
//

import SwiftUI
import SwiftData
import Charts

// MARK: - Sekme kökü

struct InsightsTab: View {
    @Environment(AppRouter.self) private var router

    var body: some View {
        @Bindable var router = router
        NavigationStack(path: $router.insightsPath) {
            InsightsView()
                .navigationDestination(for: InsightsRoute.self) { route in
                    switch route {
                    case .settings:
                        SettingsView()
                    }
                }
        }
    }
}

// MARK: - Ana ekran

struct InsightsView: View {

    @Query(sort: \CravingLog.date, order: .reverse)
    private var logs: [CravingLog]
    @State private var range: InsightsRange = .all

    /// Grafikler ilk görünüşte sıfırdan büyüyerek geliyor; bu bayrak o anı işaretliyor.
    @State private var chartsAppeared = false
    /// Parmağın haftalık grafikteki ham konumu (`chartXSelection`); parmak kalkınca `nil`.
    @State private var rawSelection: Date?
    /// Güne oturtulmuş, parmak kalkınca da duran seçim.
    @State private var pinned = PinnedSelection()

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    /// SwiftData modellerini hesap katmanının anladığı sade değerlere çeviriyoruz.
    private var points: [CravingPoint] {
        logs.map {
            CravingPoint(
                date: $0.date,
                trigger: $0.trigger,
                resisted: $0.resisted,
                intensity: $0.intensity
            )
        }
    }

    private var visiblePoints: [CravingPoint] {
        CravingAggregator.filter(points, lastDays: range.days, endingAt: .now)
    }

    private var dailyTallies: [DailyTally] {
        CravingAggregator.dailyTallies(from: visiblePoints, days: 7, endingAt: .now)
    }

    private var triggerTallies: [TriggerTally] {
        CravingAggregator.triggerTallies(from: visiblePoints)
    }

    private var selectedDay: Date? { pinned.day }

    var body: some View {
        ScrollView {
            if points.isEmpty {
                EmptyState(
                    "Henüz veri yok",
                    message: "İstek kaydettikçe burada örüntülerin belirecek: hangi gün, neyle, ne kadar güçlü.",
                    artwork: .spot(.sapling)
                )
                .padding(.top, DS.Space.fiveXL)
            } else {
                VStack(spacing: DS.Space.md) {
                    Picker("Aralık", selection: $range) {
                        ForEach(InsightsRange.allCases) { option in
                            Text(option.title).tag(option)
                        }
                    }
                    .pickerStyle(.segmented)

                    summaryRow
                        .cardScrollTransition()
                    weeklyChartCard
                        .cardScrollTransition()
                    triggerChartCard
                        .cardScrollTransition()
                }
                .padding(.horizontal, DS.Layout.screenMargin)
                .padding(.top, DS.Space.xs)
                .padding(.bottom, DS.Space.xl)
            }
        }
        .navigationTitle("İstatistik")
        .background(.bgGrouped)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                // Toolbar'da `NavigationLink(value:)` kullandım: ayarlara gidiş
                // kullanıcının dokunduğu bir bağlantı, programatik bir yönlendirme
                // değil. `router.show(...)`'u bildirim/widget gibi dışarıdan gelen
                // yönlendirmelere saklıyoruz.
                NavigationLink(value: InsightsRoute.settings) {
                    Label("Ayarlar", systemImage: "gearshape")
                }
            }
        }
        .task { await growCharts() }
        .onChange(of: rawSelection) { old, new in
            pinned.update(
                old: old,
                new: new,
                snapped: ChartSelection.day(for: new, in: dailyTallies.map(\.day))
            )
        }
        // Aralık değişince seçili gün başka bir veriye ait olur; temizle.
        .onChange(of: range) { pinned.clear() }
    }

    // MARK: - Özet

    /// Bunlar grafik değil, **tek sayı**. Bir oranı çizmek yerine yazmak daha okunur —
    /// her veri parçası grafik olmak zorunda değil. Seçili aralığa göre hesaplanıyor.
    private var summaryRow: some View {
        // Üç kart yan yana: dar ekranda veya büyük yazıda sığmıyor.
        // `TodayView`'daki `statsRow` ile aynı çözüm.
        ViewThatFits(in: .horizontal) {
            HStack(spacing: DS.Space.sm) { summaryCards }
            VStack(spacing: DS.Space.sm) { summaryCards }
        }
    }

    @ViewBuilder
    private var summaryCards: some View {
        StatCard(
            "Direnme",
            value: CravingAggregator.resistanceRate(of: visiblePoints),
            format: .percent.precision(.fractionLength(0)),
            systemImage: "checkmark.shield.fill",
            tone: .accent
        )
        StatCard(
            "Ort. şiddet",
            value: CravingAggregator.averageIntensity(of: visiblePoints),
            format: .number.precision(.fractionLength(1)),
            systemImage: "bolt.fill",
            tone: .craving
        )
        StatCard(
            "Toplam",
            value: Double(visiblePoints.count),
            format: .number,
            systemImage: "book.closed.fill",
            tone: .journal
        )
    }

    // MARK: - Haftalık grafik

    /// Seri kimliği **ve** legend etiketi olarak iki yerde kullanılıyor; ikisinin
    /// aynı metin olması şart, yoksa `chartForegroundStyleScale` eşleşmesi kopar.
    /// Bu yüzden tek yerde çözüp paylaşıyoruz.
    private var resistedLabel: String { String(localized: "Direndim") }
    private var smokedLabel: String { String(localized: "İçtim") }

    /// Zaman içindeki değişim → **çubuk grafik**. Gün sayıları ayrık değerler,
    /// çizgi grafiği araya süreklilik uydururdu.
    private var weeklyChartCard: some View {
        ChartCard(title: "Son 7 gün", subtitle: "Günlük istek sayısı · Ayrıntı için bir güne basılı tut") {
            Chart {
                ForEach(dailyTallies) { tally in
                    BarMark(
                        x: .value("Gün", tally.day, unit: .day),
                        // İlk görünüşte 0'dan gerçek değerine büyüyor.
                        y: .value("Sayı", chartsAppeared ? tally.resisted : 0)
                    )
                    .foregroundStyle(by: .value("Sonuç", resistedLabel))
                    .cornerRadius(4)
                    .opacity(selectedDay == nil || selectedDay == tally.day ? 1 : 0.35)
                    // VoiceOver her çubuğu ayrı öğe olarak okur: önce etiket, sonra değer.
                    .accessibilityLabel(Text(tally.day, format: .dateTime.weekday(.wide)))
                    .accessibilityValue(Text("\(tally.resisted) direnilen istek"))

                    BarMark(
                        x: .value("Gün", tally.day, unit: .day),
                        y: .value("Sayı", chartsAppeared ? tally.smoked : 0)
                    )
                    .foregroundStyle(by: .value("Sonuç", smokedLabel))
                    .cornerRadius(4)
                    .opacity(selectedDay == nil || selectedDay == tally.day ? 1 : 0.35)
                    .accessibilityLabel(Text(tally.day, format: .dateTime.weekday(.wide)))
                    .accessibilityValue(Text("\(tally.smoked) içilen"))
                }

                // Seçili günün üstünde küçük bir özet balonu.
                if let selectedDay, let tally = dailyTallies.first(where: { $0.day == selectedDay }) {
                    RuleMark(x: .value("Gün", selectedDay, unit: .day))
                        .foregroundStyle(.clear)
                        // Balon grafik alanının içinde kalsın: `.disabled` kartın başlığının
                        // üstüne taşıyordu.
                        .annotation(position: .top, overflowResolution: .init(x: .fit(to: .chart), y: .fit(to: .chart))) {
                            SelectionBubble(tally: tally)
                        }
                }
            }
            // Renkler tasarım sisteminin grafik serilerinden: nane (`chart/1`) ve
            // mandalina (`chart/5`). Renk körlüğünün her tipinde parlaklıkları da
            // farklı; legend ve VoiceOver metni de kimliği taşıyor.
            .chartForegroundStyleScale([
                resistedLabel: Color.chart1,
                smokedLabel: Color.chart5,
            ])
            // Parmakla gezinme: dokunulan ya da sürüklenen x değeri `rawSelection`'a yazılır.
            .chartXSelection(value: $rawSelection)
            .sensoryFeedback(.chartScrub, trigger: selectedDay) { _, new in new != nil }
            .chartXAxis {
                AxisMarks(values: .stride(by: .day)) { _ in
                    AxisGridLine()
                    AxisValueLabel(format: .dateTime.weekday(.abbreviated))
                }
            }
            .chartYAxis {
                AxisMarks(position: .leading)
            }
            // İki seri var → legend zorunlu. Kimlik hiçbir zaman
            // yalnızca renge bırakılmamalı.
            .chartLegend(position: .bottom, spacing: DS.Space.sm)
            .frame(height: 220)
            .dynamicTypeSize(...DS.Layout.chartTextMax)
            .animation(DS.Motion.snappy, value: selectedDay)
        }
    }

    // MARK: - Tetikleyici grafiği

    /// Kategori karşılaştırması → **yatay çubuk**. Yedi dilimli pasta grafiği
    /// okunmaz olurdu; yatay çubukta hem sıralama hem uzun etiketler rahat.
    /// Tek seri olduğu için legend'a gerek yok — başlık zaten ne olduğunu söylüyor.
    private var triggerChartCard: some View {
        ChartCard(title: "Tetikleyiciler", subtitle: "En sık görülenden aza") {
            Chart(triggerTallies) { tally in
                BarMark(
                    x: .value("Sayı", chartsAppeared ? tally.count : 0),
                    // `String(localized:)` şart: `PlottableValue.value` `Plottable`
                    // istiyor, `LocalizedStringResource` o protokole uymuyor.
                    // Çözümü view katmanında yapıyoruz — dili okumanın doğru yeri burası.
                    y: .value("Tetikleyici", String(localized: tally.trigger.title))
                )
                .foregroundStyle(Color.chart2)
                .cornerRadius(4)
                .accessibilityLabel(Text(tally.trigger.title))
                .accessibilityValue(Text("\(tally.count) kayıt"))
                .annotation(position: .trailing, alignment: .leading) {
                    Text(tally.count.formatted())
                        .font(.caption.monospacedDigit())
                        .foregroundStyle(.labelSecondary)
                        .opacity(chartsAppeared ? 1 : 0)
                }
            }
            // Y ekseninin sırasını biz veriyoruz; yoksa Charts alfabetik sıralar
            // ve "en sıktan aza" düzeni bozulur.
            .chartYScale(domain: triggerTallies.map { String(localized: $0.trigger.title) })
            // Büyürken eksen de büyümesin: ölçeği en büyük değere sabitliyoruz. %15 pay:
            // en uzun çubuğun sağındaki sayı etiketi kartın dışına taşıyordu.
            .chartXScale(domain: 0...(Double(max(triggerTallies.map(\.count).max() ?? 1, 1)) * 1.15))
            .chartXAxis(.hidden)
            .chartYAxis {
                AxisMarks(preset: .aligned, position: .leading) {
                    AxisValueLabel()
                }
            }
            .frame(height: CGFloat(triggerTallies.count) * 36 + 20)
            .dynamicTypeSize(...DS.Layout.chartTextMax)
        }
    }

    /// Grafikleri bir kez sıfırdan büyütür. Kısa bekleme: 0'lı hâlin önce çizilmesi
    /// gerekiyor (Bugün'deki sayaçla aynı sebep).
    private func growCharts() async {
        guard !chartsAppeared else { return }
        if reduceMotion {
            chartsAppeared = true
            return
        }
        try? await Task.sleep(for: .milliseconds(150))
        withAnimation(DS.Motion.smooth) { chartsAppeared = true }
    }
}

// MARK: - Parçalar

/// Seçili günün özeti: gün adı ve iki sayı. Renk noktası legend'la aynı.
private struct SelectionBubble: View {
    let tally: DailyTally

    var body: some View {
        VStack(alignment: .leading, spacing: DS.Space.threeXS) {
            Text(tally.day, format: .dateTime.weekday(.wide).day().month(.abbreviated))
                .font(.caption.weight(.semibold))
                .foregroundStyle(.labelPrimary)
            row(color: .chart1, text: "Direndim \(tally.resisted)")
            row(color: .chart5, text: "İçtim \(tally.smoked)")
        }
        .padding(.horizontal, DS.Space.sm)
        .padding(.vertical, DS.Space.xs)
        .background(.bgGroupedSecondary, in: .rect(cornerRadius: DS.Radius.sm))
        .elevation(.floating)
    }

    private func row(color: Color, text: LocalizedStringKey) -> some View {
        HStack(spacing: DS.Space.twoXS) {
            Circle().fill(color).frame(width: 8, height: 8)
            Text(text)
                .font(.caption.monospacedDigit())
                .foregroundStyle(.labelSecondary)
        }
    }
}

/// Grafikleri aynı kart iskeletine oturtur — başlık/altyazı düzeni her yerde aynı olsun.
private struct ChartCard<Content: View>: View {
    let title: LocalizedStringKey
    let subtitle: LocalizedStringKey
    @ViewBuilder let content: Content

    var body: some View {
        VStack(alignment: .leading, spacing: DS.Space.sm) {
            VStack(alignment: .leading, spacing: DS.Space.threeXS) {
                Text(title)
                    .font(.headline)
                    .foregroundStyle(.labelPrimary)
                    .accessibilityAddTraits(.isHeader)
                Text(subtitle)
                    .font(.footnote)
                    .foregroundStyle(.labelSecondary)
            }
            content
        }
        .padding(DS.Layout.cardPadding)
        .cardSurface()
    }
}

#Preview {
    InsightsTab()
        .environment(AppRouter())
        // Ayarlar'a geçilince `SettingsView` okuyor.
        .environment(NotificationScheduler())
        .modelContainer(SampleData.container)
}
