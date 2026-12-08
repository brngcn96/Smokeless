//
//  JournalView.swift
//  Smokeless
//

import SwiftUI
import SwiftData

// MARK: - Sekme kökü

struct JournalTab: View {
    @Environment(AppRouter.self) var router

    var body: some View {
        @Bindable var router = router
        NavigationStack(path: $router.journalPath) {
            JournalView()
                .navigationDestination(for: JournalRoute.self) { route in
                    switch route {
                    case .entry(let id):
                        JournalEntryView(entryID: id)
                    }
                }
        }
    }
}

// MARK: - Ana ekran

/// Filtre durumunu tutan decorator.
///
/// Neden ikiye böldük: `@Query`'nin filtresi `init` içinde kuruluyor, yani sorguyu
/// yapan view filtreyi **dışarıdan** almak zorunda. Durumu aynı view'da tutamayız.
struct JournalView: View {
    @State private var filter: JournalFilter = .all

    var body: some View {
        // `filter` değişince `JournalList` yeni bir `init` ile yeniden kuruluyor,
        // dolayısıyla `@Query` yeni predicate'le baştan çalışıyor.
        JournalList(filter: filter)
            .navigationTitle("Günlük")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Picker("Filtre", selection: $filter) {
                        ForEach(JournalFilter.allCases) { option in
                            Text(option.title).tag(option)
                        }
                    }
                    .pickerStyle(.menu)
                }
            }
    }
}

/// Sorguyu yapan liste.
struct JournalList: View {
    @Query private var logs: [CravingLog]
    @Environment(\.modelContext) private var context
    private let filter: JournalFilter

    /// `@Query`'yi elle kurmanın yolu: alt çizgili yazımla property wrapper'ın
    /// **kendisine** atıyoruz. `logs` sarılmış değer, `_logs` decoratornın kendisi.
    init(filter: JournalFilter) {
        self.filter = filter
        _logs = Query(
            filter: filter.predicate,
            sort: \CravingLog.date,
            order: .reverse
        )
    }

    var body: some View {
        // Saat, tarih değişince başlıklar ("Bugün" → "Dün") güncellensin diye.
        TimelineView(.everyMinute) { context in
            List {
                ForEach(JournalSections.group(logs, date: \.date), id: \.day) { section in
                    Section(JournalSections.title(for: section.day, now: context.date)) {
                        ForEach(section.items) { log in
                            NavigationLink(value: JournalRoute.entry(id: log.persistentModelID)) {
                                JournalRow(log: log)
                            }
                            .listRowBackground(Color.bgGroupedSecondary)
                        }
                        // Bölümün kendi indeksleri geliyor; o bölümün dizisinden siliyoruz.
                        .onDelete { offsets in delete(offsets, from: section.items) }
                    }
                }
            }
        }
        .scrollContentBackground(.hidden)
        .background(.bgGrouped)
        .overlay {
            if logs.isEmpty {
                emptyState
            }
        }
        // Silinince orta şiddette tek bir dokunuş. Yalnızca sayı **azalınca**: yeni
        // kayıt eklenince titremesin.
        .sensoryFeedback(.entryDeleted, trigger: logs.count) { old, new in new < old }
    }

    /// Hiç kayıt yoksa Pofi davet ediyor; filtre boş bıraktıysa yalnızca bilgi veriyor.
    @ViewBuilder private var emptyState: some View {
        if filter == .all {
            EmptyState(
                "Günlüğün boş",
                message: "Bir istek geldiğinde “İstek geldi”ye dokun. Ne zaman, neden geldiğini birlikte görelim.",
                artwork: .pofi(.happy)
            )
        } else {
            EmptyState(
                "Bu filtrede kayıt yok",
                message: "Başka bir filtre seç ya da tüm kayıtlara dön.",
                systemImage: "line.3.horizontal.decrease.circle",
                tone: .neutral
            )
        }
    }

    private func delete(_ offsets: IndexSet, from items: [CravingLog]) {
        // Silme `context`'te işaretleniyor; SwiftData kaydetmeyi kendisi yönetiyor.
        for index in offsets {
            context.delete(items[index])
        }
    }
}


// MARK: - Alt ekran

struct JournalEntryView: View {
    let entryID: PersistentIdentifier

    @Environment(\.modelContext) private var context

    /// Kimlikten kaydı geri buluyoruz.
    ///
    /// ⚠️ **`context.model(for:)` kullanmıyoruz.** O metot kayıt bulunamadığında `nil`
    /// döndürmüyor — **geçersizleşmiş (invalidated) bir nesne** döndürüyor. Nesnenin
    /// herhangi bir alanına dokunduğun anda uygulama çöküyor:
    ///
    ///     Fatal error: This model instance was invalidated because its backing
    ///     data could no longer be found in the store.
    ///
    /// `FetchDescriptor` ile aramak güvenli: kayıt yoksa dizi boş döner, `nil` alırız
    /// ve aşağıdaki `else` dalı devreye girer.
    private var log: CravingLog? {
        let id = entryID
        var descriptor = FetchDescriptor<CravingLog>(
            predicate: #Predicate { $0.persistentModelID == id }
        )
        descriptor.fetchLimit = 1
        return try? context.fetch(descriptor).first
    }

    var body: some View {
        Group {
            if let log {
                Form {
                    Section("İstek") {
                        LabeledContent("Şiddet", value: "\(log.intensity) / 10")
                        LabeledContent("Tetikleyici") {
                            Text(log.trigger.title)
                        }

                        // İki ayrı `Text`, tek satırlık üçlü operatör değil: literaller
                        // ancak `LocalizedStringKey` konumunda göründüğünde kataloğa
                        // toplanıyor. `value:` parametresi `StringProtocol` aldığı için
                        // eski hâli derleniyor ama hiç çevrilmiyordu.
                        LabeledContent("Sonuç") {
                            if log.resisted { Text("Direndim") } else { Text("İçtim") }
                        }
                    }

                    Section("Zaman") {
                        LabeledContent(
                            "Tarih",
                            value: log.date.formatted(date: .abbreviated, time: .shortened)
                        )
                    }

                    if !log.note.isEmpty {
                        Section("Not") {
                            Text(log.note)
                        }
                    }
                }
            } else {
                ContentUnavailableView(
                    "Kayıt bulunamadı",
                    systemImage: "questionmark.folder",
                    description: Text("Bu kayıt silinmiş olabilir.")
                )
            }
        }
        .navigationTitle("İstek Kaydı")
        .navigationBarTitleDisplayMode(.inline)
    }
}

// MARK: - Parçalar

/// Günlük satırı. Figma › Lists & Cards › Journal Entry Row.
///
/// Sonuç yargılamadan gösteriliyor: "Direndim" yeşil rozet, "İçtim" nötr rozet;
/// kırmızı yok. Renk tek başına anlam taşımıyor: ikon ve rozet metni de söylüyor.
private struct JournalRow: View {
    let log: CravingLog
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    /// Erişilebilirlik boyutlarında yan yana sığmıyor; aynı çocuklar alt alta
    /// diziliyor. `AnyLayout` kimliği koruduğu için geçiş animasyonlu, state kaybolmuyor.
    private var layout: AnyLayout {
        dynamicTypeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: DS.Space.xs))
            : AnyLayout(HStackLayout(spacing: DS.Space.sm))
    }

    var body: some View {
        layout {
            IconTile(
                log.resisted ? "checkmark.shield.fill" : "flame.fill",
                tone: log.resisted ? .accent : .craving,
                size: .medium
            )

            VStack(alignment: .leading, spacing: DS.Space.threeXS) {
                Text(log.trigger.title)
                    .font(.body)
                    .foregroundStyle(.labelPrimary)
                Text("\(log.date.formatted(date: .omitted, time: .shortened)) · Şiddet \(log.intensity)/10")
                    .font(.subheadline)
                    .monospacedDigit()
                    .foregroundStyle(.labelSecondary)
            }
            .frame(maxWidth: .infinity, alignment: .leading)

            if log.resisted {
                Badge("Direndim", tone: .accent)
            } else {
                Badge("İçtim", tone: .neutral)
            }
        }
        .padding(.vertical, DS.Space.twoXS)
        .accessibilityElement(children: .combine)
    }
}

#Preview {
    JournalTab()
        .environment(AppRouter())
        .modelContainer(SampleData.container)
}
