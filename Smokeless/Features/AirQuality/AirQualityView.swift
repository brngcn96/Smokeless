//
//  AirQualityView.swift
//  Smokeless
//

import SwiftUI
import Charts

struct AirQualityView: View {
    @Environment(AirQualityStore.self) private var store

    /// Konum şimdilik sabit. CoreLocation izin akışı ayrı bir konu — sordurmadan
    /// önce kullanıcıya *neden* gerektiğini anlatan bir ekran gerekir.
    private let latitude = 41.0082
    private let longitude = 28.9784
    
    let namespace: Namespace.ID

    var body: some View {
        ScrollView {
            VStack(spacing: 16) {
                content
            }
            .padding(.horizontal, 20)
            .padding(.vertical, 8)
        }
        .navigationTitle("Hava Kalitesi")
        .navigationBarTitleDisplayMode(.inline)
        .background(Color(.systemGroupedBackground))
        .task { await store.loadIfNeeded(latitude: latitude, longitude: longitude) }
        .animation(.snappy, value: store.state)
        .navigationTransition(.zoom(sourceID: TodayRoute.airQuality, in: namespace))
    }

    @ViewBuilder
    private var content: some View {
        switch store.state {
        case .idle, .loading:
            ProgressView("Yükleniyor…")
                .frame(maxWidth: .infinity, minHeight: 200)

        case .loaded(let points):
            if let current = points.current(at: .now) {
                currentCard(current)
            }
            chartCard(points)

        case .failed(let error):
            ContentUnavailableView {
                Label("Veri alınamadı", systemImage: "aqi.medium")
            } description: {
                Text(error.message)
            } actions: {
                Button("Tekrar dene") {
                    Task { await store.reload(latitude: latitude, longitude: longitude) }
                }
            }
            .frame(minHeight: 240)
        }
    }

    private func currentCard(_ point: AirQualityPoint) -> some View {
        VStack(spacing: 6) {
            Text("Şu an")
                .font(.subheadline)
                .foregroundStyle(.secondary)
            Text(point.band.title)
                .font(.system(.largeTitle, design: .rounded).weight(.bold))
                .lineLimit(1)
                .minimumScaleFactor(0.5)
            Text("PM2.5 · \(point.pm25.formatted(.number.precision(.fractionLength(1)))) µg/m³")
                .font(.footnote)
                .foregroundStyle(.tertiary)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 24)
        .cardSurface()
        .accessibilityElement(children: .combine)
    }

    private func chartCard(_ points: [AirQualityPoint]) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Bugün")
                .font(.headline)

            // **Çizgi grafik**, çubuk değil: hava kalitesi sürekli bir büyüklük,
            // saatler arasında ara değerleri var. Günlük istek sayıları ayrıktı,
            // orada çubuk doğruydu — biçim veriye göre seçilir.
            Chart(points) { point in
                LineMark(
                    x: .value("Saat", point.date),
                    y: .value("PM2.5", point.pm25)
                )
                .interpolationMethod(.catmullRom)
                .accessibilityLabel(Text(point.date, format: .dateTime.hour().minute()))
                .accessibilityValue(Text("PM 2.5, \(point.pm25.formatted(.number.precision(.fractionLength(1)))) mikrogram"))
            }
            .chartXAxis {
                AxisMarks(values: .stride(by: .hour, count: 6)) {
                    AxisGridLine()
                    AxisValueLabel(format: .dateTime.hour())
                }
            }
            .frame(height: 180)
            .accessibilityLabel("Gün boyunca PM 2.5 değişimi")
        }
        .padding(16)
        .cardSurface()
    }
}
