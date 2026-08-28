//
//  MotivationStore.swift
//  Smokeless
//

import Foundation

/// Günün sözünün durumunu tutan model.
///
/// **Neden burada ayrı bir nesne meşru** (Faz 1'deki "her ekrana ViewModel şart değil"
/// tartışmasını hatırla): async iş akışı var, iptal yönetimi var, dallanan durum var
/// ve view'ın ömründen uzun yaşaması gerekiyor. Dört kriterin dördü de sağlanıyor.
@Observable
final class MotivationStore {

    /// Yükleme durumu.
    ///
    /// `isLoading: Bool` + `quote: Quote?` + `error: String?` şeklinde üç ayrı alan
    /// tutmuyoruz. O yapıda "hem yükleniyor hem hata var" gibi **anlamsız durumlar
    /// temsil edilebilir** olurdu. Enum ile aynı anda tek bir durumda olmak garanti.
    enum State: Equatable {
        case idle
        case loading
        case loaded(Quote)
        case failed(QuoteServiceError)
    }

    private(set) var state: State = .idle

    private let service: any QuoteService

    // Depolama ve takvim de dışarıdan geliyor. Testte gerçek `UserDefaults.standard`
    // kullanırsak testler birbirini ve senin simülatörünü kirletir; ayrı bir suite
    // verip izole ediyoruz. `QuitCalculator`'da `now`'ı parametre yapmakla aynı fikir.
    @ObservationIgnored private let defaults: UserDefaults
    @ObservationIgnored private let calendar: Calendar

    init(
        service: any QuoteService = LiveQuoteService(),
        defaults: UserDefaults = .standard,
        calendar: Calendar = .current
    ) {
        self.service = service
        self.defaults = defaults
        self.calendar = calendar
    }

    // MARK: - Yükleme

    /// Bugüne ait bir söz varsa onu gösterir, yoksa ağdan çeker.
    ///
    /// `now` parametre çünkü "yarın açılınca yeni söz gelir mi" sorusunu test
    /// edebilmemiz lazım. Varsayılanı `.now` olduğu için çağıran taraf yazmıyor.
    func loadIfNeeded(now: Date = .now) async {
        guard case .idle = state else { return }

        if let cached = cachedQuote(on: now) {
            state = .loaded(cached)
            return
        }

        await reload(now: now)
    }

    /// Koşulsuz yeniden dener — "Tekrar dene" butonu için. Önbelleği atlar.
    func reload(now: Date = .now) async {
        state = .loading
        do {
            let quote = try await service.randomQuote()
            cache(quote, on: now)
            state = .loaded(quote)
        } catch {
            // Typed throws: `error` doğrudan `QuoteServiceError`, cast yok.
            //
            // İptal edilmiş bir isteği hata olarak göstermiyoruz — kullanıcı
            // ekrandan çıktığı için iptal olmuştur, ekranda kırmızı yazı görmemeli.
            state = error == .cancelled ? .idle : .failed(error)
        }
    }

    // MARK: - Önbellek

    /// Saklanan söz bugüne aitse döner, değilse `nil`.
    private func cachedQuote(on now: Date) -> Quote? {
        guard
            let day = defaults.object(forKey: StorageKey.cachedQuoteDay) as? Date,
            calendar.isDate(day, inSameDayAs: now),
            let data = defaults.data(forKey: StorageKey.cachedQuote),
            let quote = try? JSONDecoder().decode(Quote.self, from: data)
        else {
            return nil
        }
        return quote
    }

    private func cache(_ quote: Quote, on now: Date) {
        guard let data = try? JSONEncoder().encode(quote) else { return }
        defaults.set(data, forKey: StorageKey.cachedQuote)
        defaults.set(now, forKey: StorageKey.cachedQuoteDay)
    }
}
