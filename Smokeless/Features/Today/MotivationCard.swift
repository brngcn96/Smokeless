//
//  MotivationCard.swift
//  Smokeless
//

import SwiftUI

/// "Günün sözü" kartı — dört durumu da ayrı ayrı karşılıyor.
///
/// Ağ isteği yapan her ekranın **dört hâli** vardır ve dördü de tasarlanmalı:
/// boş, yükleniyor, dolu, hatalı. Sadece "dolu" hâlini tasarlamak, kullanıcıyı
/// bağlantı koptuğunda boş ekranla baş başa bırakır.
struct MotivationCard: View {
    @Environment(MotivationStore.self) private var store

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Label("Günün sözü", systemImage: "quote.opening")
                .font(.subheadline.weight(.medium))
                .foregroundStyle(.secondary)

            content
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(16)
        .background(.background, in: .rect(cornerRadius: 20))
        // `.task` view göründüğünde başlar, **kaybolduğunda otomatik iptal edilir**.
        // UIKit'te `viewWillDisappear`'da elle `cancel()` çağırman gereken şey.
        .task { await store.loadIfNeeded() }
        .animation(.snappy, value: store.state)
    }

    @ViewBuilder
    private var content: some View {
        switch store.state {
        case .idle, .loading:
            HStack(spacing: 8) {
                ProgressView().controlSize(.small)
                Text("Yükleniyor…")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
            .frame(maxWidth: .infinity, alignment: .leading)

        case .loaded(let quote):
            VStack(alignment: .leading, spacing: 6) {
                Text(quote.text)
                    .font(.callout)
                    .italic()
                Text("— \(quote.author)")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

        case .failed(let error):
            VStack(alignment: .leading, spacing: 8) {
                Text(error.message)
                    .font(.footnote)
                    .foregroundStyle(.secondary)

                Button("Tekrar dene") {
                    Task { await store.reload() }
                }
                .font(.footnote.weight(.medium))
                .buttonStyle(.bordered)
            }
        }
    }
}

#Preview("Yüklendi") {
    MotivationCard()
        .environment(MotivationStore(service: PreviewQuoteService(result: .success(
            Quote(id: 1, text: "Bırakmanın en iyi zamanı dündü. İkincisi bugün.", author: "Atasözü")
        ))))
        .padding()
        .background(Color(.systemGroupedBackground))
}

#Preview("Hata") {
    MotivationCard()
        .environment(MotivationStore(service: PreviewQuoteService(result: .failure(.offline))))
        .padding()
        .background(Color(.systemGroupedBackground))
}

/// Preview'lar için sahte servis — ağa çıkmadan her durumu gösterebiliyoruz.
/// Protokol kullanmanın somut faydası bu.
nonisolated struct PreviewQuoteService: QuoteService {
    let result: Result<Quote, QuoteServiceError>

    func randomQuote() async throws(QuoteServiceError) -> Quote {
        switch result {
        case .success(let quote): quote
        case .failure(let error): throw error
        }
    }
}
