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
    /// Kurulumdaki "Ne zamandır içiyordun?" (Faz 11 Parça 5). Enum ham değeriyle saklanıyor.
    @AppStorage(StorageKey.smokingHistory) private var smokingHistory = StorageDefault.smokingHistory
    @AppStorage(StorageKey.reminderEnabled) private var reminderEnabled = StorageDefault.reminderEnabled
    @AppStorage(StorageKey.reminderMinutes) private var reminderMinutes = StorageDefault.reminderMinutes
    @AppStorage(StorageKey.milestoneNotificationsEnabled)
    private var milestoneNotificationsEnabled = StorageDefault.milestoneNotificationsEnabled

    /// İzin durumu ve izin isteği. Planlamayı bu ekran yapmıyor: tercihi yazması
    /// yeterli, `NotificationSync` değişikliği görüp planı yeniden kuruyor.
    @Environment(NotificationScheduler.self) private var notifications
    @Environment(\.openURL) private var openURL

    @State private var isConfirmingReset = false

    /// Arka plan aktörünü kurmak için gereken container buradan geliyor.
    /// `.modelContainer(...)` context'i environment'a koymuştu; container da
    /// context'in üzerinden erişilebiliyor.
    @Environment(\.modelContext) private var modelContext

    @State private var isWorking = false
    @State private var summary: CravingSummary?
    #if DEBUG
    @State private var pendingNotifications: [String] = []
    /// "Tanıtımı yeniden göster" bayrağı kapatıyor; `RootView`'daki tanıtım katmanı geliyor.
    @AppStorage(StorageKey.onboardingCompleted) private var onboardingCompleted = false
    #endif

    /// Bırakma tarihi artık `@AppStorage`'da değil, `QuitAttempt` modelinde.
    /// Sebebi Faz 2'de not düşmüştük: bu bir **tercih** değil, geçmişi olan bir olgu.
    @Query(sort: \QuitAttempt.startDate, order: .reverse)
    private var attempts: [QuitAttempt]

    private var activeAttempt: QuitAttempt? {
        attempts.first(where: \.isActive)
    }

    var body: some View {
        Form {
            // `Group` burada görünür bir şey çizmiyor; içindeki her satıra aynı
            // modifier'ı tek seferde uygulamanın yolu.
            Group {
                quitSection
                habitSection
                projectionSection
                notificationSection
                #if DEBUG
                developerSection
                #endif
                dangerSection
            }
            .listRowBackground(Color.bgGroupedSecondary)
        }
        .navigationTitle("Ayarlar")
        .navigationBarTitleDisplayMode(.inline)
        // Form'un kendi sistem gri zeminini gizleyip tasarım sisteminin
        // gruplu zeminini koyuyoruz; satırlar `bgGroupedSecondary` kartlar.
        .scrollContentBackground(.hidden)
        .background(.bgGrouped)
        // Toggle, Stepper, DatePicker ve butonlar marka rengini buradan alıyor.
        .tint(.accentDefault)
        // Hiç deneme yoksa bir tane aç.
        .task {
            if activeAttempt == nil {
                _ = QuitAttempt.activeOrNew(in: modelContext)
            }
        }
        // İzin iOS Ayarları'nda değişmiş olabilir; ekran her açıldığında taze oku.
        .task { await notifications.refreshPermission() }
    }

    // MARK: - Bölümler

    private var quitSection: some View {
        Section {
            DatePicker(
                selection: quitDate,
                in: ...Date.now,
                displayedComponents: [.date, .hourAndMinute]
            ) {
                RowLabel("Bırakma zamanı", systemImage: "flag.fill", tone: .accent)
            }
        } header: {
            Text("Bırakma")
        } footer: {
            Text("Sayaç bu andan itibaren işliyor. Geçmiş bir tarih seçebilirsin.")
        }
    }

    private var habitSection: some View {
        Section {
            // Stepper'ın etiketinde `LabeledContent` + `Label` dikey diziliyordu
            // (ikon başlığın üstüne çıkıyordu); düz bir HStack satırı tek hatta tutuyor.
            Stepper(value: $cigarettesPerDay, in: 1...80) {
                stepperLabel("Günde", systemImage: "flame.fill", tone: .craving, value: cigarettesPerDay)
            }

            Stepper(value: $cigarettesPerPack, in: 1...50) {
                stepperLabel("Pakette", systemImage: "shippingbox.fill", tone: .neutral, value: cigarettesPerPack)
            }
            
            LabeledContent {
                TextField(
                    "Paket fiyatı",
                    value: $pricePerPack,
                    format: .currency(code: currencyCode)
                )
                .keyboardType(.decimalPad)
                .multilineTextAlignment(.trailing)
                .labelsHidden()
            } label: {
                RowLabel("Paket fiyatı", systemImage: "banknote.fill", tone: .milestone)
            }

            // Form içinde radio yerine sistemin seçicisi: satırın sağında seçili değer,
            // dokununca menü (`RadioGroup` belgesindeki ayrım).
            Picker(selection: $smokingHistory) {
                ForEach(SmokingHistory.allCases) { history in
                    Text(history.title).tag(history)
                }
            } label: {
                RowLabel("Sigara geçmişi", systemImage: "hourglass", tone: .air)
            }
        } header: {
            Text("Alışkanlığın")
        } footer: {
            Text("Bıraktığın gündeki tüketimini gir — hesaplamalar buna dayanıyor. Sigara geçmişin, Bugün’deki isli Pofi’nin başlangıç rengini belirler.")
        }
    }

    private var projectionSection: some View {
        Section("Kazancın") {
            projectionRow("Günlük", systemImage: "sun.max.fill", amount: dailyCost)
            projectionRow("Aylık", systemImage: "calendar", amount: dailyCost * 30.44)
            projectionRow("Yıllık", systemImage: "sparkles", amount: dailyCost * 365.25)
        }
        .monospacedDigit()
    }

    private func stepperLabel(_ title: LocalizedStringKey, systemImage: String, tone: DS.Tone, value: Int) -> some View {
        let count = Text("\(value) sigara")
            .foregroundStyle(.labelSecondary)
            .monospacedDigit()
        // Büyük yazıda yan yana sığmazsa değer başlığın altına iner.
        return ViewThatFits(in: .horizontal) {
            HStack {
                RowLabel(title, systemImage: systemImage, tone: tone)
                Spacer(minLength: DS.Space.xs)
                count
            }
            VStack(alignment: .leading, spacing: DS.Space.twoXS) {
                RowLabel(title, systemImage: systemImage, tone: tone)
                count
            }
        }
    }

    private func projectionRow(_ title: LocalizedStringKey, systemImage: String, amount: Double) -> some View {
        LabeledContent {
            Text(amount, format: .currency(code: currencyCode))
        } label: {
            RowLabel(title, systemImage: systemImage, tone: .accent)
        }
    }

    private var notificationSection: some View {
        Section {
            Toggle(isOn: $reminderEnabled.animation()) {
                RowLabel("Günlük hatırlatıcı", systemImage: "bell.fill", tone: .journal)
            }

            if reminderEnabled {
                DatePicker(selection: reminderTime, displayedComponents: .hourAndMinute) {
                    RowLabel("Saat", systemImage: "clock.fill", tone: .neutral)
                }
            }

            Toggle(isOn: $milestoneNotificationsEnabled.animation()) {
                RowLabel("Kilometre taşları", systemImage: "flag.checkered", tone: .milestone)
            }

            if isPermissionBlocking {
                Button("Ayarlar'ı aç", action: openNotificationSettings)
            }
        } header: {
            Text("Bildirimler")
        } footer: {
            if isPermissionBlocking {
                Text("Bildirim izni kapalı. Smokeless'ın bildirim göndermesi için iOS Ayarları'nda izin ver.")
            } else {
                Text("Kilometre taşı bildirimi, vücudun bir sonraki eşiğe ulaştığı anda gelir.")
            }
        }
        // Anahtar açılınca izin iste. Sistem penceresi yalnızca bir kez, durum
        // "sorulmadı" iken çıkıyor; reddedilmişse yukarıdaki satır Ayarlar'a yönlendiriyor.
        .onChange(of: reminderEnabled) { _, isOn in
            if isOn { requestPermissionIfNeeded() }
        }
        .onChange(of: milestoneNotificationsEnabled) { _, isOn in
            if isOn { requestPermissionIfNeeded() }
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

            // Akış kayıtlı değerlerden başlıyor; "Atla" denen adım hiçbir şeyi değiştirmiyor.
            Button("Tanıtımı yeniden göster") {
                onboardingCompleted = false
            }

            Button("5 sn sonra deneme bildirimi") {
                Task {
                    await notifications.scheduleTestNotification()
                    await refreshPendingNotifications()
                }
            }

            // Dokununca yeniden sayıyor: plan, bir anahtar değiştikten hemen sonra
            // arka planda yazıldığı için ekran açıldığındaki sayı eskimiş olabilir.
            Button {
                Task { await refreshPendingNotifications() }
            } label: {
                LabeledContent("Bekleyen bildirim", value: pendingNotifications.count.formatted())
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
        .task { await refreshPendingNotifications() }
    }

    private func refreshPendingNotifications() async {
        pendingNotifications = await notifications.pendingIdentifiers()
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

    /// Kullanıcı bildirim istiyor ama izin reddedilmiş. Tercih kapatılmıyor (niyet bu),
    /// yalnızca neden çalışmadığı söyleniyor; izin verilince plan kendiliğinden yazılıyor.
    private var isPermissionBlocking: Bool {
        notifications.permission == .denied && (reminderEnabled || milestoneNotificationsEnabled)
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

    private func requestPermissionIfNeeded() {
        guard notifications.permission == .notDetermined else { return }
        Task { await notifications.requestPermission() }
    }

    /// iOS Ayarları'nda doğrudan bu uygulamanın bildirim sayfasını açar.
    private func openNotificationSettings() {
        guard let url = URL(string: UIApplication.openNotificationSettingsURLString) else { return }
        openURL(url)
    }

    private func resetAll() {
        activeAttempt?.startDate = .now
        cigarettesPerDay = StorageDefault.cigarettesPerDay
        cigarettesPerPack = StorageDefault.cigarettesPerPack
        pricePerPack = StorageDefault.pricePerPack
        smokingHistory = StorageDefault.smokingHistory
        reminderEnabled = StorageDefault.reminderEnabled
        reminderMinutes = StorageDefault.reminderMinutes
        milestoneNotificationsEnabled = StorageDefault.milestoneNotificationsEnabled
    }
}

// MARK: - Satır etiketi

/// Figma "List Row": solda küçük renkli ikon karosu, yanında başlık. iOS Ayarlar
/// uygulamasındaki düzen. `Label` olarak kurduk ki Form onu satır etiketi olarak
/// tanısın: hizalama, separator girintisi ve VoiceOver metni (yalnızca başlık)
/// kendiliğinden doğru geliyor.
private struct RowLabel: View {
    let title: LocalizedStringKey
    let systemImage: String
    let tone: DS.Tone

    init(_ title: LocalizedStringKey, systemImage: String, tone: DS.Tone) {
        self.title = title
        self.systemImage = systemImage
        self.tone = tone
    }

    var body: some View {
        Label {
            Text(title)
                .foregroundStyle(.labelPrimary)
        } icon: {
            IconTile(systemImage, tone: tone, size: .small)
        }
    }
}

#Preview {
    NavigationStack {
        SettingsView()
    }
    .environment(NotificationScheduler())
}
