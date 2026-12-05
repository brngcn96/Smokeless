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

    var body: some View {
        ScrollView {
            if points.isEmpty {
                ContentUnavailableView(
                    "Henüz veri yok",
                    systemImage: "chart.xyaxis.line",
                    description: Text("İstek kaydettikçe burada grafikler oluşacak.")
                )
                .padding(.top, 80)
            } else {
                VStack(spacing: 16) {
                    Picker("Aralık", selection: $range) {
                        ForEach(InsightsRange.allCases) { option in
                            Text(option.title).tag(option)
                        }
                    }
                    .pickerStyle(.segmented)
                    summaryRow
                    weeklyChartCard
                    triggerChartCard
                }
                .padding(.horizontal, 20)
                .padding(.vertical, 8)
            }
        }
        .navigationTitle("İstatistik")
        .background(Color(.systemGroupedBackground))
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
    }

    // MARK: - Özet

    /// Bunlar grafik değil, **tek sayı**. Bir oranı çizmek yerine yazmak daha okunur —
    /// her veri parçası grafik olmak zorunda değil.
    private var summaryRow: some View {
        // Üç kutu yan yana: dar ekranda veya büyük yazıda sığmıyor.
        // `TodayView`'daki `statsRow` ile aynı çözüm.
        ViewThatFits(in: .horizontal) {
            HStack(spacing: 12) { summaryTiles }
            VStack(spacing: 12) { summaryTiles }
        }
    }

    @ViewBuilder
    private var summaryTiles: some View {
        Group {
            SummaryTile(
                title: "Direnme",
                value: CravingAggregator.resistanceRate(of: points)
                    .formatted(.percent.precision(.fractionLength(0))),
                systemImage: "shield.fill"
            )
            SummaryTile(
                title: "Ort. şiddet",
                value: CravingAggregator.averageIntensity(of: points)
                    .formatted(.number.precision(.fractionLength(1))),
                systemImage: "waveform.path.ecg"
            )
            SummaryTile(
                title: "Toplam",
                value: points.count.formatted(),
                systemImage: "list.bullet"
            )
        }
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
        ChartCard(title: "Son 7 gün", subtitle: "Günlük istek sayısı") {
            Chart(dailyTallies) { tally in
                BarMark(
                    x: .value("Gün", tally.day, unit: .day),
                    y: .value("Sayı", tally.resisted)
                )
                .foregroundStyle(by: .value("Sonuç", resistedLabel))
                .cornerRadius(4)
                // VoiceOver her çubuğu ayrı öğe olarak okur: önce etiket, sonra değer.
                .accessibilityLabel(Text(tally.day, format: .dateTime.weekday(.wide)))
                .accessibilityValue(Text("\(tally.resisted) direnilen istek"))

                BarMark(
                    x: .value("Gün", tally.day, unit: .day),
                    y: .value("Sayı", tally.smoked)
                )
                .foregroundStyle(by: .value("Sonuç", smokedLabel))
                .cornerRadius(4)
                .accessibilityLabel(Text(tally.day, format: .dateTime.weekday(.wide)))
                .accessibilityValue(Text("\(tally.smoked) içilen"))
            }
            // Renk körlüğü: yeşil/turuncu ikilisi deuteranopi ve protanopide
            // birbirine yakın düşüyor. Teal/turuncu her tipte ayırt edilebiliyor.
            .chartForegroundStyleScale([
                resistedLabel: Color.teal,
                smokedLabel: Color.orange
            ])
            .chartXAxis {
                AxisMarks(values: .stride(by: .day)) { value in
                    AxisGridLine()
                    AxisValueLabel(format: .dateTime.weekday(.abbreviated))
                }
            }
            .chartYAxis {
                AxisMarks(position: .leading)
            }
            // İki seri var → legend zorunlu. Kimlik hiçbir zaman
            // yalnızca renge bırakılmamalı.
            .chartLegend(position: .bottom, spacing: 12)
            .frame(height: 200)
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
                    x: .value("Sayı", tally.count),
                    // `String(localized:)` şart: `PlottableValue.value` `Plottable`
                    // istiyor, `LocalizedStringResource` o protokole uymuyor.
                    // Çözümü view katmanında yapıyoruz — dili okumanın doğru yeri burası.
                    y: .value("Tetikleyici", String(localized: tally.trigger.title))
                )
                .foregroundStyle(Color.accentColor)
                .cornerRadius(4)
                .accessibilityLabel(Text(tally.trigger.title))
                .accessibilityValue(Text("\(tally.count) kayıt"))
                .annotation(position: .trailing, alignment: .leading) {
                    Text(tally.count.formatted())
                        .font(.caption.monospacedDigit())
                        .foregroundStyle(.secondary)
                }
            }
            // Y ekseninin sırasını biz veriyoruz; yoksa Charts alfabetik sıralar
            // ve "en sıktan aza" düzeni bozulur.
            .chartYScale(domain: triggerTallies.map { String(localized: $0.trigger.title) })
            .chartXAxis(.hidden)
            .chartYAxis {
                AxisMarks(preset: .aligned, position: .leading) {
                    AxisValueLabel()
                }
            }
            .frame(height: CGFloat(triggerTallies.count) * 36 + 20)
        }
    }
}

// MARK: - Parçalar

private struct SummaryTile: View {
    let title: LocalizedStringKey
    let value: String
    let systemImage: String

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Image(systemName: systemImage)
                .foregroundStyle(.tint)
            Text(value)
                .font(.title3.weight(.semibold))
                .monospacedDigit()
                .lineLimit(1)
                .minimumScaleFactor(0.6)
            Text(title)
                .font(.caption)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(14)
        .background(.background, in: .rect(cornerRadius: 20))
        .accessibilityElement(children: .combine)
    }
}

/// Grafikleri aynı kart iskeletine oturtur — başlık/altyazı düzeni her yerde aynı olsun.
private struct ChartCard<Content: View>: View {
    let title: LocalizedStringKey
    let subtitle: LocalizedStringKey
    @ViewBuilder let content: Content

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.headline)
                Text(subtitle)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            content
        }
        .padding(16)
        .background(.background, in: .rect(cornerRadius: 20))
    }
}

#Preview {
    InsightsTab()
        .environment(AppRouter())
        // Ayarlar'a geçilince `SettingsView` okuyor.
        .environment(NotificationScheduler())
        .modelContainer(SampleData.container)
}
