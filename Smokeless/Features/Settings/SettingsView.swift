//
//  SettingsView.swift
//  Smokeless
//

import SwiftUI
import SwiftData

/// Kullanıcının bırakma bilgilerini ve alışkanlık verilerini düzenlediği ekran.
///
/// Veriler `@AppStorage` ile `UserDefaults`'ta tutuluyor. Bu bilinçli bir seçim:
/// bunlar **tercih**, geçmişi olan **kayıt** değil. Faz 2'de SwiftData geldiğinde
/// istek kayıtları oraya gidecek ama bu değerler burada kalacak.
///
/// Tek istisna `quitDate` — aslında bir tercih değil, geçmişi olan bir olgu
/// ("kaç kez bıraktın, ne zaman"). Faz 2'de `QuitAttempt` modeline taşıyacağız.
struct SettingsView: View {

    // MARK: - Kalıcı tercihler

    @AppStorage(StorageKey.cigarettesPerDay) private var cigarettesPerDay = StorageDefault.cigarettesPerDay
    @AppStorage(StorageKey.cigarettesPerPack) private var cigarettesPerPack = StorageDefault.cigarettesPerPack
    @AppStorage(StorageKey.pricePerPack) private var pricePerPack = StorageDefault.pricePerPack
    @AppStorage(StorageKey.reminderEnabled) private var reminderEnabled = StorageDefault.reminderEnabled
    @AppStorage(StorageKey.reminderMinutes) private var reminderMinutes = StorageDefault.reminderMinutes

    @State private var isConfirmingReset = false

    /// Arka plan aktörünü kurmak için gereken container buradan geliyor.
    /// `.modelContainer(...)` context'i environment'a koymuştu; container da
    /// context'in üzerinden erişilebiliyor.
    @Environment(\.modelContext) private var modelContext

    @State private var isWorking = false
    @State private var summary: CravingSummary?

    /// Bırakma tarihi artık `@AppStorage`'da değil, `QuitAttempt` modelinde.
    /// Sebebi Faz 2'de not düşmüştük: bu bir **tercih** değil, geçmişi olan bir olgu.
    @Query(sort: \QuitAttempt.startDate, order: .reverse)
    private var attempts: [QuitAttempt]

    private var activeAttempt: QuitAttempt? {
        attempts.first(where: \.isActive)
    }

    var body: some View {
        Form {
            quitSection
            habitSection
            projectionSection
            reminderSection
            #if DEBUG
            developerSection
            #endif
            dangerSection
        }
        .navigationTitle("Ayarlar")
        .navigationBarTitleDisplayMode(.inline)
        // Hiç deneme yoksa bir tane aç.
        .task {
            if activeAttempt == nil {
                _ = QuitAttempt.activeOrNew(in: modelContext)
            }
        }
    }

    // MARK: - Bölümler

    private var quitSection: some View {
        Section {
            DatePicker(
                "Bırakma zamanı",
                selection: quitDate,
                in: ...Date.now,
                displayedComponents: [.date, .hourAndMinute]
            )
        } header: {
            Text("Bırakma")
        } footer: {
            Text("Sayaç bu andan itibaren işliyor. Geçmiş bir tarih seçebilirsin.")
        }
    }

    private var habitSection: some View {
        Section {
            Stepper(value: $cigarettesPerDay, in: 1...80) {
                LabeledContent("Günde") {
                    Text("\(cigarettesPerDay) sigara")
                }
            }

            Stepper(value: $cigarettesPerPack, in: 1...50) {
                LabeledContent("Pakette") {
                    Text("\(cigarettesPerPack) sigara")
                }
            }
            
            LabeledContent("Paket fiyatı") {
                TextField(
                    "Paket fiyatı",
                    value: $pricePerPack,
                    format: .currency(code: currencyCode)
                )
                .keyboardType(.decimalPad)
                .multilineTextAlignment(.trailing)
                .labelsHidden()
            }
        } header: {
            Text("Alışkanlığın")
        } footer: {
            Text("Bıraktığın gündeki tüketimini gir — hesaplamalar buna dayanıyor.")
        }
    }

    private var projectionSection: some View {
        Section("Kazancın") {
            LabeledContent("Günlük", value: dailyCost.formatted(.currency(code: currencyCode)))
            LabeledContent("Aylık", value: (dailyCost * 30.44).formatted(.currency(code: currencyCode)))
            LabeledContent("Yıllık", value: (dailyCost * 365.25).formatted(.currency(code: currencyCode)))
        }
        .monospacedDigit()
    }

    private var reminderSection: some View {
        Section {
            Toggle("Günlük hatırlatıcı", isOn: $reminderEnabled.animation())

            if reminderEnabled {
                DatePicker(
                    "Saat",
                    selection: reminderTime,
                    displayedComponents: .hourAndMinute
                )
            }
        } header: {
            Text("Hatırlatıcı")
        } footer: {
            Text("Bildirimler henüz devrede değil; şimdilik yalnızca tercih kaydediliyor.")
        }
    }

    private var dangerSection: some View {
        Section {
            Button("Tüm ayarları sıfırla", role: .destructive) {
                isConfirmingReset = true
            }
            .frame(maxWidth: .infinity, alignment: .center)
        } footer: {
            Text(verbatim: "Smokeless \(appVersion)")
                .frame(maxWidth: .infinity, alignment: .center)
        }
        .confirmationDialog(
            "Tüm ayarlar varsayılana dönecek.",
            isPresented: $isConfirmingReset,
            titleVisibility: .visible
        ) {
            Button("Sıfırla", role: .destructive, action: resetAll)
            Button("Vazgeç", role: .cancel) {}
        }
    }

    #if DEBUG
    /// Yalnızca Debug derlemelerinde görünür. `CravingStore` aktörünü gerçek bir işte
    /// kullanıyor: 500 kayıt üretmek ana thread'de yapılsa arayüz donardı.
    private var developerSection: some View {
        Section {
            Button("500 örnek kayıt üret") {
                run { try await $0.seedDemoData(count: 500) }
            }

            Button("Tüm kayıtları sil", role: .destructive) {
                run { try await $0.deleteAllCravings() }
            }

            if let summary {
                LabeledContent("Kayıt", value: summary.total.formatted())
                LabeledContent("Direnme", value: summary.resistanceRate.formatted(.percent.precision(.fractionLength(0))))
                LabeledContent("Ort. şiddet", value: summary.averageIntensity.formatted(.number.precision(.fractionLength(1))))
            }
        } header: {
            HStack {
                Text("Geliştirici")
                if isWorking {
                    Spacer()
                    ProgressView().controlSize(.mini)
                }
            }
        } footer: {
            Text("Yalnızca Debug derlemesinde görünür. İşler arka plan aktöründe döner.")
        }
        .disabled(isWorking)
        .task { await refreshSummary() }
    }

    /// Aktör işini çalıştırıp özeti tazeler.
    ///
    /// `Task { }` bir eşzamanlılık bağlamı açıyor: buradaki kod `await` edebilir ve
    /// buton dokunuşunu bloklamaz. Aktörün metotları `await` ile çağrılıyor çünkü
    /// başka bir izolasyon alanına geçiyoruz.
    private func run(_ work: @escaping @Sendable (CravingStore) async throws -> Void) {
        isWorking = true
        let store = CravingStore(modelContainer: modelContext.container)
        Task {
            defer { isWorking = false }
            do {
                try await work(store)
                await refreshSummary()
            } catch {
                print("Aktör işi başarısız: \(error)")
            }
        }
    }

    private func refreshSummary() async {
        let store = CravingStore(modelContainer: modelContext.container)
        summary = try? await store.summary(since: .distantPast)
    }
    #endif

    // MARK: - Türetilmiş değerler

    /// Günlük maliyet. Tek doğruluk kaynağı ilkesi: bunu ayrıca saklamıyoruz,
    /// her zaman girdilerden hesaplıyoruz.
    private var dailyCost: Double {
        guard cigarettesPerPack > 0 else { return 0 }
        return Double(cigarettesPerDay) / Double(cigarettesPerPack) * pricePerPack
    }

    private var currencyCode: String {
        Locale.current.currency?.identifier ?? "TRY"
    }

    private var appVersion: String {
        Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "1.0"
    }

    // MARK: - Binding köprüleri

    // `@AppStorage` yalnızca Bool, Int, Double, String, URL, Data ve
    // RawRepresentable tiplerini saklayabiliyor — `Date` listede yok.
    // Bu yüzden `Double` olarak saklayıp `DatePicker`'a elle kurulmuş bir
    // `Binding` veriyoruz. `Binding(get:set:)` her iki yönü de bizim tanımladığımız
    // bir kanal açıyor; SwiftUI için normal bir binding'den farkı yok.

    /// Bırakma tarihi artık modelde. `Binding` yine elle kuruluyor ama bu kez
    /// `@AppStorage`'ın `Date` saklayamaması yüzünden değil — kaynağın optional
    /// bir model nesnesi olması yüzünden.
    private var quitDate: Binding<Date> {
        Binding(
            get: { activeAttempt?.startDate ?? .now },
            set: { newValue in activeAttempt?.startDate = newValue }
        )
    }

    /// Hatırlatıcı saati gece yarısından itibaren dakika olarak saklanıyor —
    /// tam tarih saklasaydık "her gün 20:00" anlamı kaybolurdu.
    private var reminderTime: Binding<Date> {
        Binding(
            get: {
                Calendar.current.date(
                    bySettingHour: reminderMinutes / 60,
                    minute: reminderMinutes % 60,
                    second: 0,
                    of: .now
                ) ?? .now
            },
            set: { newValue in
                let parts = Calendar.current.dateComponents([.hour, .minute], from: newValue)
                reminderMinutes = (parts.hour ?? 20) * 60 + (parts.minute ?? 0)
            }
        )
    }

    // MARK: - Eylemler

    private func resetAll() {
        activeAttempt?.startDate = .now
        cigarettesPerDay = StorageDefault.cigarettesPerDay
        cigarettesPerPack = StorageDefault.cigarettesPerPack
        pricePerPack = StorageDefault.pricePerPack
        reminderEnabled = StorageDefault.reminderEnabled
        reminderMinutes = StorageDefault.reminderMinutes
    }
}

#Preview {
    NavigationStack {
        SettingsView()
    }
}
