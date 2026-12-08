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
        VStack(alignment: .leading, spacing: DS.Space.sm) {
            Label {
                Text("Günün sözü")
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(.featureJournalOnSubtle)
            } icon: {
                // Sabit punto değil metin stili: ikon da Dynamic Type'la büyüsün.
                Image(systemName: "quote.opening")
                    .font(.body)
                    .foregroundStyle(.featureJournalDefault)
            }
            .accessibilityAddTraits(.isHeader)

            content
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(DS.Space.lg)
        .background(.featureJournalSubtle, in: .rect(cornerRadius: DS.Radius.lg))
        // `.task` view göründüğünde başlar, **kaybolduğunda otomatik iptal edilir**.
        // UIKit'te `viewWillDisappear`'da elle `cancel()` çağırman gereken şey.
        .task { await store.loadIfNeeded() }
        .animation(DS.Motion.smooth, value: store.state)
    }

    @ViewBuilder
    private var content: some View {
        switch store.state {
        case .idle, .loading, .loaded:
            // Yüklenirken de aynı yerleşim çiziliyor, yer tutucu bir sözle; `skeleton`
            // onu gri bloklara çeviriyor. Söz gelince kart zıplamadan içerik beliriyor.
            quote(store.state.quote ?? .placeholder)
                .skeleton(store.state.quote == nil)

        case .failed(let error):
            VStack(alignment: .leading, spacing: DS.Space.xs) {
                Text(error.message)
                    .font(.subheadline)
                    .foregroundStyle(.labelSecondary)

                Button("Tekrar dene") {
                    Task { await store.reload() }
                }
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(.featureJournalOnSubtle)
                .buttonStyle(.borderless)
                .frame(minHeight: DS.Size.hitTarget)
            }
        }
    }

    private func quote(_ quote: Quote) -> some View {
        VStack(alignment: .leading, spacing: DS.Space.xs) {
            Text(quote.text)
                .font(.roundedTitle3)
                .foregroundStyle(.labelPrimary)
                .fixedSize(horizontal: false, vertical: true)
            Text("— \(quote.author)")
                .font(.subheadline)
                .foregroundStyle(.featureJournalOnSubtle)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .combine)
    }
}

private extension MotivationStore.State {
    var quote: Quote? {
        if case .loaded(let quote) = self { quote } else { nil }
    }
}

private extension Quote {
    /// İskeletin biçimi: gerçek bir söz uzunluğunda iki satır ve kısa bir yazar.
    static let placeholder = Quote(id: 0, text: "Bin millik yolculuk tek bir adımla başlar.", author: "Lao Tzu")
}

#Preview("Yüklendi") {
    MotivationCard()
        .environment(MotivationStore(service: PreviewQuoteService(result: .success(
            Quote(id: 1, text: "Bırakmanın en iyi zamanı dündü. İkincisi bugün.", author: "Atasözü")
        ))))
        .padding(DS.Layout.screenMargin)
        .background(.bgGrouped)
}

#Preview("Yükleniyor") {
    MotivationCard()
        .environment(MotivationStore(service: PreviewQuoteService(result: nil)))
        .padding(DS.Layout.screenMargin)
        .background(.bgGrouped)
}

#Preview("Hata") {
    MotivationCard()
        .environment(MotivationStore(service: PreviewQuoteService(result: .failure(.offline))))
        .padding(DS.Layout.screenMargin)
        .background(.bgGrouped)
}

/// Preview'lar için fake service — ağa çıkmadan her durumu gösterebiliyoruz.
/// Protokol kullanmanın somut faydası bu.
nonisolated struct PreviewQuoteService: QuoteService {
    /// `nil`: hiç cevap vermez (yükleniyor hâlini göstermek için).
    let result: Result<Quote, NetworkError>?

    func randomQuote() async throws(NetworkError) -> Quote {
        guard let result else {
            try? await Task.sleep(for: .seconds(3_600))
            throw .offline
        }
        switch result {
        case .success(let quote): return quote
        case .failure(let error): throw error
        }
    }
}
