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

/// Filtre durumunu tutan sarmalayıcı.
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

    /// `@Query`'yi elle kurmanın yolu: alt çizgili yazımla property wrapper'ın
    /// **kendisine** atıyoruz. `logs` sarılmış değer, `_logs` sarmalayıcının kendisi.
    init(filter: JournalFilter) {
        _logs = Query(
            filter: filter.predicate,
            sort: \CravingLog.date,
            order: .reverse
        )
    }

    var body: some View {
        List {
            ForEach(logs) { log in
                NavigationLink(value: JournalRoute.entry(id: log.persistentModelID)) {
                    JournalRow(log: log)
                }
            }
            .onDelete(perform: delete)
        }
        .overlay {
            if logs.isEmpty {
                ContentUnavailableView(
                    "Kayıt yok",
                    systemImage: "book.pages",
                    description: Text("Bu filtreye uyan kayıt bulunamadı.")
                )
            }
        }
    }

    private func delete(_ offsets: IndexSet) {
        // Silme `context`'te işaretleniyor; SwiftData kaydetmeyi kendisi yönetiyor.
        for index in offsets {
            context.delete(logs[index])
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

private struct JournalRow: View {
    let log: CravingLog

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: log.resisted ? "shield.fill" : "flame.fill")
                .foregroundStyle(log.resisted ? .green : .orange)
                .frame(width: 24)

            VStack(alignment: .leading, spacing: 2) {
                Text(log.trigger.title)
                    .font(.subheadline.weight(.medium))
                Text(log.date, format: .dateTime.day().month(.abbreviated).hour().minute())
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            Spacer(minLength: 0)

            Text("\(log.intensity)")
                .font(.callout.monospacedDigit().weight(.semibold))
                .foregroundStyle(.secondary)
        }
    }
}

#Preview {
    JournalTab()
        .environment(AppRouter())
        .modelContainer(SampleData.container)
}
