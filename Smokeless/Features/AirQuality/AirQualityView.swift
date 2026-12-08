//
//  AirQualityView.swift
//  Smokeless
//

import SwiftUI
import Charts

struct AirQualityView: View {
    @Environment(AirQualityStore.self) private var store
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    /// Konum şimdilik sabit. CoreLocation izin akışı ayrı bir konu — sordurmadan
    /// önce kullanıcıya *neden* gerektiğini anlatan bir ekran gerekir.
    private let latitude = 41.0082
    private let longitude = 28.9784

    let namespace: Namespace.ID

    /// Çizgi grafik ilk görünüşte tabandan yükseliyor.
    @State private var chartAppeared = false

    var body: some View {
        ScrollView {
            VStack(spacing: DS.Space.md) {
                content
            }
            .padding(.horizontal, DS.Layout.screenMargin)
            .padding(.vertical, DS.Space.xs)
        }
        .navigationTitle("Hava Kalitesi")
        .navigationBarTitleDisplayMode(.inline)
        .background(.bgGrouped)
        .task { await store.loadIfNeeded(latitude: latitude, longitude: longitude) }
        .animation(DS.Motion.snappy, value: store.state)
        .navigationTransition(.zoom(sourceID: TodayRoute.airQuality, in: namespace))
    }

    @ViewBuilder
    private var content: some View {
        switch store.state {
        case .idle, .loading:
            // Spinner yerine sayfanın kendi iskeleti: veri gelince düzen zıplamıyor.
            // Yer tutucu değerler `.skeleton` ile gri bloklara dönüşüyor.
            currentCard(.placeholder)
                .skeleton(true)
            chartCard([])
                .skeleton(true)

        case .loaded(let points):
            if let current = points.current(at: .now) {
                currentCard(current)
                    .transition(.rise)
            }
            chartCard(points)
                .transition(.rise)

        case .failed(let error):
            EmptyState(
                "Veri alınamadı",
                message: error.message,
                artwork: .pofi(.support)
            ) {
                Button("Tekrar dene") {
                    Task { await store.reload(latitude: latitude, longitude: longitude) }
                }
                .buttonStyle(.tinted)
            }
            .padding(.top, DS.Space.xl)
        }
    }

    private func currentCard(_ point: AirQualityPoint) -> some View {
        let tone = point.band.tone
        return HStack(spacing: DS.Space.md) {
            IconTile("aqi.medium", tone: tone, size: .large)
                // iOS 18: sembol yavaşça "nefes alıyor" — ekran canlı veri gösteriyor.
                // Reduce Motion'da sistem bu efekti kendisi durduruyor.
                .symbolEffect(.breathe, options: .repeat(.continuous))
            VStack(alignment: .leading, spacing: DS.Space.twoXS) {
                Text("Şu an")
                    .font(.subheadline)
                    .foregroundStyle(.labelSecondary)
                Text(point.band.title)
                    .font(.roundedTitle)
                    .foregroundStyle(.labelPrimary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.5)
                Text("PM2.5 · \(point.pm25.formatted(.number.precision(.fractionLength(1)))) µg/m³")
                    .font(.footnote.monospacedDigit())
                    .foregroundStyle(.labelSecondary)
            }
            Spacer(minLength: 0)
        }
        .padding(DS.Layout.cardPadding)
        .frame(maxWidth: .infinity, alignment: .leading)
        // Bant rengini yalnızca ikon karosu taşıyor; kart nötr. Kartın tamamını
        // tonla boyamayı denedik: "Çok kötü"nün kırmızı zemininde ikincil yazı
        // 4.5:1'in altında kalıyordu (InsightsRulesTests yakaladı).
        .cardSurface()
        .accessibilityElement(children: .combine)
    }

    private func chartCard(_ points: [AirQualityPoint]) -> some View {
        VStack(alignment: .leading, spacing: DS.Space.sm) {
            Text("Bugün")
                .font(.headline)
                .foregroundStyle(.labelPrimary)

            // **Çizgi grafik**, çubuk değil: hava kalitesi sürekli bir büyüklük,
            // saatler arasında ara değerleri var. Günlük istek sayıları ayrıktı,
            // orada çubuk doğruydu — biçim veriye göre seçilir.
            Chart(points) { point in
                // Çizginin altını hafif bir degradeyle dolduruyoruz: tek seri,
                // alan yalnızca okumayı kolaylaştırıyor, yeni bilgi taşımıyor.
                AreaMark(
                    x: .value("Saat", point.date),
                    y: .value("PM2.5", chartAppeared ? point.pm25 : 0)
                )
                .interpolationMethod(.catmullRom)
                .foregroundStyle(
                    LinearGradient(
                        colors: [Color.featureAirVivid.opacity(0.25), Color.featureAirVivid.opacity(0)],
                        startPoint: .top, endPoint: .bottom
                    )
                )

                LineMark(
                    x: .value("Saat", point.date),
                    y: .value("PM2.5", chartAppeared ? point.pm25 : 0)
                )
                .interpolationMethod(.catmullRom)
                .foregroundStyle(Color.featureAirVivid)
                .lineStyle(StrokeStyle(lineWidth: 2.5, lineCap: .round))
                .accessibilityLabel(Text(point.date, format: .dateTime.hour().minute()))
                .accessibilityValue(Text("PM 2.5, \(point.pm25.formatted(.number.precision(.fractionLength(1)))) mikrogram"))
            }
            // Büyürken ekseni sabit tut: yoksa y ölçeği 0'dan büyüyen veriye uyar
            // ve çizgi yerinde dururken eksen etiketleri koşar.
            .chartYScale(domain: 0...max(points.map(\.pm25).max() ?? 10, 10))
            .chartXAxis {
                AxisMarks(values: .stride(by: .hour, count: 6)) {
                    AxisGridLine()
                    AxisValueLabel(format: .dateTime.hour())
                }
            }
            .frame(height: 180)
            .dynamicTypeSize(...DS.Layout.chartTextMax)
            .accessibilityLabel("Gün boyunca PM 2.5 değişimi")
            .task(id: points.isEmpty) { await growChart(hasData: !points.isEmpty) }
        }
        .padding(DS.Layout.cardPadding)
        .cardSurface()
    }

    private func growChart(hasData: Bool) async {
        guard hasData, !chartAppeared else { return }
        if reduceMotion {
            chartAppeared = true
            return
        }
        try? await Task.sleep(for: .milliseconds(150))
        withAnimation(DS.Motion.smooth) { chartAppeared = true }
    }
}

private extension AirQualityPoint {
    /// Skeleton için yer tutucu: metinler gerçek uzunluğa yakın olsun ki
    /// gri bloklar veri gelince aynı yere otursun.
    static var placeholder: AirQualityPoint {
        AirQualityPoint(date: .now, pm25: 12.3, aqi: 20)
    }
}
