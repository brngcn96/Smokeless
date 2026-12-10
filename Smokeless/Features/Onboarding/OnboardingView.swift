//
//  OnboardingView.swift
//  Smokeless
//

import SwiftUI
import SwiftData

/// Tanıtım ve ilk kurulum (Faz 11). İlk açılışta `RootView`'da sekmelerin üstünde
/// tam ekran bir katman.
///
/// İki bölüm, tek akış: kaydırılan 4 slayt, ardından "İleri" ile geçilen 4 kurulum
/// adımı. Hangi aşamada olunduğu tek bir değerde (`OnboardingStage`); sıra, geri ve
/// atla kuralları o tipte, testli. Bu view yalnızca aşamayı çiziyor ve düğmeleri
/// bağlıyor: `CravingLoggerView`'daki adım düzeninin aynısı.
///
/// Akış bitince bayrak açılıyor; `RootView`'daki katman bayrağa bağlı olduğu için
/// kendiliğinden kalkıyor. Bu view kendini kapatmıyor (`dismiss` yok).
struct OnboardingView: View {
    @AppStorage(StorageKey.onboardingCompleted) private var isCompleted = false
    @AppStorage(StorageKey.milestoneNotificationsEnabled)
    private var milestoneNotificationsEnabled = StorageDefault.milestoneNotificationsEnabled

    @Environment(\.modelContext) private var modelContext
    @Environment(NotificationScheduler.self) private var notifications

    @State private var stage: OnboardingStage = .first
    /// Kurulumda girilen değerler; akışın sonunda, yalnızca onaylanan adımlar yazılıyor.
    @State private var draft = OnboardingDraft.current(quitDate: .now)
    /// Süren deneme. Fotoğraf adımı doğrudan ona yazıyor, bırakma zamanı sonda.
    @State private var attempt: QuitAttempt?
    /// Bildirim izni istenirken düğmeler kilitli; çift dokunuş iki istek açmasın.
    @State private var isRequestingPermission = false
    /// Fiyat alanı odakta mı? Odaktayken ana düğme "Bitti" oluyor ve yalnızca
    /// klavyeyi kapatıyor. "İleri"den önce de odak kapatılıyor: biçimli
    /// (`value:format:`) `TextField` iOS 27 simülatöründe değeri yazarken güncelliyor;
    /// hedefimiz iOS 18 ve orada denemedik. Odağı kapatmak düzenlemeyi her durumda
    /// bitiriyor; ne zaman yazdığına bağlı kalmıyoruz.
    @FocusState private var isEditingPrice: Bool

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                ZStack {
                    content
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)

                bottomBar
            }
            .background(.bgGrouped)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { toolbar }
        }
        // Stepper, DatePicker ve düğmeler marka rengini buradan alıyor.
        .tint(.accentDefault)
        .task { prepareAttempt() }
    }

    // MARK: - Aşamalar

    @ViewBuilder private var content: some View {
        switch stage {
        case .intro:
            // Bütün slaytlar aynı dalda: sayfa değişince pager yeniden kurulmuyor,
            // yalnızca seçimi değişiyor.
            IntroPager(page: introPage)
                .transition(.opacity)
        case .setup(let step):
            setupView(step)
                // Her adım ayrı bir kimlik: adım değişince eskisi gidip yenisi geliyor,
                // aradaki geçiş oynuyor.
                .id(step)
                .transition(.rise)
        }
    }

    @ViewBuilder private func setupView(_ step: SetupStep) -> some View {
        switch step {
        case .quitDate:
            QuitDateStep(date: $draft.quitDate)
        case .habit:
            HabitStep(draft: $draft, isEditingPrice: $isEditingPrice)
        case .smokingHistory:
            SmokingHistoryStep(history: $draft.smokingHistory)
        case .photo:
            PhotoStep(attempt: attempt)
        case .notifications:
            NotificationStep()
        }
    }

    /// Pager'ın seçimi `stage`'in içindeki sayfa. Kaydırınca aşama da değişiyor.
    private var introPage: Binding<IntroPage> {
        Binding(
            get: {
                if case .intro(let page) = stage { page } else { .counter }
            },
            set: { stage = .intro($0) }
        )
    }

    // MARK: - Düğmeler

    private var bottomBar: some View {
        VStack(spacing: DS.Space.sm) {
            if case .intro(let page) = stage {
                PageIndicator(count: IntroPage.allCases.count, current: page.rawValue)
                    .padding(.bottom, DS.Space.xs)
            }

            // Ekran altındaki ana eylem tam genişlik (`DSButtonStyle` belgesindeki gibi
            // genişlik etikete veriliyor, stile değil).
            Button(action: primaryAction) {
                Text(primaryTitle)
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(.filled)
            .controlSize(.large)

            if stage == .setup(.notifications) {
                Button("Şimdi değil", action: finish)
                    .font(.body.weight(.semibold))
                    .frame(maxWidth: .infinity, minHeight: DS.Size.hitTarget)
                    .contentShape(.rect)
            }
        }
        .disabled(isRequestingPermission)
        .padding(.horizontal, DS.Layout.screenMargin)
        .padding(.top, DS.Space.sm)
        .padding(.bottom, DS.Space.md)
    }

    @ToolbarContentBuilder private var toolbar: some ToolbarContent {
        // Kurulumda geri dönülebilir; ilk adımdan geri son slayta.
        if case .setup = stage, let previous = stage.previous {
            ToolbarItem(placement: .topBarLeading) {
                Button("Geri", systemImage: "chevron.backward") { go(to: previous) }
            }
        }
        // Son adımda "Atla" yok: altta "Şimdi değil" aynı işi görüyor.
        if stage != .setup(.notifications) {
            ToolbarItem(placement: .topBarTrailing) {
                Button("Atla", action: skip)
                    .disabled(isRequestingPermission)
            }
        }
    }

    private var primaryTitle: LocalizedStringKey {
        // Ondalık klavyede "Return" yok; fiyat yazılırken ana düğme klavyeyi kapatıyor.
        // Klavyenin üstüne ayrı bir "Bitti" (`ToolbarItem(placement: .keyboard)`)
        // koymuştuk: iOS 27'de yüzen bir düğme olarak çıkıyor ve klavyenin üstüne
        // binen bu çubuğun köşesini örtüyordu. Tek düğme, iki eylem çakışmıyor;
        // donanım klavyesinde (yazılım klavyesi çıkmazken) de görünür.
        if isEditingPrice { return "Bitti" }
        return switch stage {
        case .intro(let page):
            page == IntroPage.allCases.last ? "Başlayalım" : "İleri"
        case .setup(.notifications):
            "Bildirimleri aç"
        case .setup:
            "İleri"
        }
    }

    // MARK: - Eylemler

    private func primaryAction() {
        if isEditingPrice {
            isEditingPrice = false
            return
        }
        switch stage {
        case .intro:
            advance()
        case .setup(.notifications):
            enableNotifications()
        case .setup(let step):
            draft.confirm(step)
            advance()
        }
    }

    private func skip() {
        isEditingPrice = false
        guard let target = stage.skipped else { return finish() }
        go(to: target)
    }

    private func advance() {
        guard let next = stage.next else { return finish() }
        go(to: next)
    }

    private func go(to target: OnboardingStage) {
        // Reduce Motion'da `.rise` kendiliğinden yalnızca solup belirmeye dönüyor.
        withAnimation(DS.Motion.smooth) { stage = target }
    }

    /// Kilometre taşı bildirimini açar ve izni ister. Sistem penceresi yalnızca bir kez
    /// çıkıyor; daha önce karar verildiyse istek pencere göstermeden dönüyor. Reddedilse
    /// de tercih açık kalıyor (Ayarlar'daki davranışla aynı): izin verilince plan
    /// kendiliğinden yazılır.
    private func enableNotifications() {
        isRequestingPermission = true
        milestoneNotificationsEnabled = true
        Task {
            await notifications.requestPermission()
            isRequestingPermission = false
            finish()
        }
    }

    private func finish() {
        if let attempt {
            draft.apply(attempt: attempt)
        }
        isCompleted = true
    }

    /// Süren denemeyi bulur ya da açar; taslağın bırakma zamanı ondan başlıyor.
    /// Yeni kurulumda Bugün ekranı (katmanın altında) denemeyi çoktan açmış oluyor;
    /// aynı context'teki henüz kaydedilmemiş ekleme de sorguda görünüyor.
    private func prepareAttempt() {
        guard attempt == nil else { return }
        let active = QuitAttempt.activeOrNew(in: modelContext)
        attempt = active
        draft.quitDate = active.startDate
    }
}

#Preview {
    OnboardingView()
        .environment(NotificationScheduler())
        .modelContainer(for: [QuitAttempt.self, CravingLog.self], inMemory: true)
}
