//
//  TodayView.swift
//  Smokeless
//

import SwiftUI
import SwiftData

// MARK: - Sekme kökü

/// "Bugün" sekmesinin navigasyon yığını.
///
/// Her sekmenin **kendi** `NavigationStack`'i var. UIKit'te her sekmeye ayrı bir
/// `UINavigationController` vermeye karşılık geliyor: bir sekmede derine inip
/// diğerine geçtiğinde geri döndüğünde bıraktığın yerde oluyorsun.
struct TodayTab: View {
    @Environment(AppRouter.self) private var router
    /// Geçişin iki ucunu eşleştiren namespace. `@Namespace` her view örneği
    /// için benzersiz bir kimlik üretiyor; kaynak ve hedef aynı alanı paylaşmalı.
    @Namespace private var milestoneTransition

    var body: some View {
        // Yol (`path`) router'da yaşıyor, view'da değil. Bu sayede navigasyon
        // programatik olarak da sürülebiliyor — bildirimden gelip doğrudan bir
        // ekranı açmak gibi (Faz 7).
        @Bindable var router = router
        NavigationStack(path: $router.todayPath) {
            TodayView(namespace: milestoneTransition)
                .navigationDestination(for: TodayRoute.self) { route in
                    switch route {
                    case .allMilestones:
                        MilestonesView(namespace: milestoneTransition)
                    case .airQuality:
                        AirQualityView(namespace: milestoneTransition)
                    }
                }
        }
        // Faz 11 Parça 5: isli Pofi, içeriğin önünde yüzen yuvarlak buton. Toolbar düğmesi
        // değil, yığının üstünde bir katman: toolbar 44 pt'lik bir düğmeye sıkıştırıyordu.
        // Gezinme çubuğunun sağında, büyük başlığın yanında duruyor; kaydırınca yerinde
        // kalıp içeriğin üstünden geçiyor. Alt ekranlarda (kilometre taşları, hava kalitesi)
        // gizli, onların araç çubuğuna binmesin.
        .overlay(alignment: .topTrailing) {
            ZStack {
                if router.todayPath.isEmpty {
                    RecoveryButton()
                        .transition(.opacity)
                }
            }
            .animation(DS.Motion.smooth, value: router.todayPath.isEmpty)
            .padding(.top, DS.Space.twoXS)
            .padding(.trailing, DS.Layout.screenMargin)
        }
    }
}

// MARK: - Ana ekran

struct TodayView: View {
    @Environment(AppRouter.self) private var router
    @Environment(\.modelContext) private var modelContext
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    /// Zoom geçişinin namespace'i. `TodayTab` sahibi, buraya parametre geliyor.
    ///
    /// `@Namespace` **burada tanımlanamaz**: `MilestonesView`'ın da aynı namespace'i
    /// görmesi gerekiyor ve iki view kardeş. Ortak parent'ları `TodayTab` — orada
    /// üretiliyor, ikisi de kopyasını alıyor. `Namespace.ID` bir değer, kopyalanınca
    /// aynı kimliği taşıyor.
    let namespace: Namespace.ID

    /// Bırakma denemeleri, en yeniden eskiye.
    @Query(sort: \QuitAttempt.startDate, order: .reverse)
    private var attempts: [QuitAttempt]

    /// Pofi'nin duygusu için yalnızca **son** kayıt lazım. `fetchLimit: 1` ile
    /// veritabanından tek satır geliyor; bütün günlüğü belleğe almıyoruz.
    @Query(Self.latestLogDescriptor) private var latestLogs: [CravingLog]

    @AppStorage(StorageKey.cigarettesPerDay) private var cigarettesPerDay = StorageDefault.cigarettesPerDay
    @AppStorage(StorageKey.cigarettesPerPack) private var cigarettesPerPack = StorageDefault.cigarettesPerPack
    @AppStorage(StorageKey.pricePerPack) private var pricePerPack = StorageDefault.pricePerPack

    /// İlk açılışta sayılar 0'dan başlayıp gerçek değerine kayıyor. Bir kez: sekmeler
    /// arasında gidip gelince yeniden saymıyor (`@State` view yaşadıkça duruyor).
    @State private var hasCountedUp = false

    /// Son kutlanan taş. `CelebrationRecord` `RawRepresentable` (ham değeri `String`)
    /// olduğu için `@AppStorage` onu doğrudan saklıyor; hiç kutlama yoksa `nil`.
    @AppStorage(StorageKey.celebratedMilestone) private var celebrationRecord: CelebrationRecord?

    private var activeAttempt: QuitAttempt? {
        attempts.first(where: \.isActive)
    }

    /// Hesap motoru her `body` turunda yeniden kuruluyor — sorun değil, `struct`
    /// yaratmak neredeyse bedava ve böylece hep güncel ayarlarla çalışıyor.
    private var calculator: QuitCalculator {
        QuitCalculator(
            quitDate: activeAttempt?.startDate ?? .now,
            cigarettesPerDay: cigarettesPerDay,
            cigarettesPerPack: cigarettesPerPack,
            pricePerPack: pricePerPack
        )
    }

    var body: some View {
        ScrollView {
            VStack(spacing: DS.Space.md) {
                // Saniyede bir yenilenen tek parça: sayaç kartı. Kutlama kartı da
                // burada, çünkü bir taş tam bu saniyede geçilebilir.
                TimelineView(.periodic(from: .now, by: 1)) { context in
                    VStack(spacing: DS.Space.md) {
                        if let milestone = pendingCelebration(now: context.date) {
                            celebrationCard(milestone, now: context.date)
                                .transition(.pop)
                        }
                        counterCard(now: context.date)
                    }
                }
                .entrance()

                // Dakikada bir yeterli: para ve sigara sayısı saniyede gözle
                // görülür şekilde değişmiyor. Gereksiz re-render = pil tüketimi.
                TimelineView(.everyMinute) { context in
                    VStack(spacing: DS.Space.md) {
                        statsRow(now: context.date)
                        milestonesCard(now: context.date)
                    }
                }
                .entrance(delay: 0.05)

                MotivationCard()
                    .entrance(delay: 0.1)

                airQualityEntry
                    .entrance(delay: 0.15)

                // Faz 9: bırakma günü fotoğrafı. Deneme `.task` içinde açılıyor, ilk
                // çizimde henüz olmayabilir.
                if let attempt = activeAttempt {
                    QuitPhotoCard(attempt: attempt)
                        .entrance(delay: 0.2)
                }
            }
            .padding(.horizontal, DS.Layout.screenMargin)
            .padding(.top, DS.Space.xs)
            .padding(.bottom, DS.Space.xl)
        }
        .navigationTitle("Bugün")
        .background(.bgGrouped)
        // Hiç deneme yoksa bir tane aç — sayacın başlayabilmesi için gerekli.
        .task {
            if activeAttempt == nil {
                _ = QuitAttempt.activeOrNew(in: modelContext)
            }
        }
        .task { await countUp() }
    }

    // MARK: - Parçalar

    private func counterCard(now: Date) -> some View {
        CounterCard(
            elapsed: calculator.elapsed(at: now),
            countsUp: hasCountedUp,
            mood: mood(now: now),
            next: calculator.nextMilestone(at: now),
            progress: calculator.progressToNextMilestone(at: now),
            lastCigarette: activeAttempt?.startDate
        )
    }

    /// Pofi'nin bugünkü duygusu. Kural saf ve testli (`PofiMood.current`); burada
    /// yalnızca veritabanındaki son kaydı onun anladığı küçük tipe çeviriyoruz.
    /// Kutlanmayı bekleyen bir taş varsa Pofi de kutluyor.
    private func mood(now: Date) -> PofiMood {
        let latest = latestLogs.first.map { PofiMood.RecentLog(date: $0.date, resisted: $0.resisted) }
        return PofiMood.current(
            hasNewMilestone: pendingCelebration(now: now) != nil,
            latestLog: latest,
            now: now
        )
    }

    // MARK: - Kutlama

    /// Kural saf ve testli (`MilestoneCelebration.pending`); burada yalnızca girdileri
    /// topluyoruz. Deneme henüz açılmadıysa kutlanacak bir şey yok.
    private func pendingCelebration(now: Date) -> HealthMilestone? {
        guard let attempt = activeAttempt else { return nil }
        return MilestoneCelebration.pending(
            elapsed: calculator.elapsed(at: now),
            quitDate: attempt.startDate,
            record: celebrationRecord
        )
    }

    private func celebrationCard(_ milestone: HealthMilestone, now: Date) -> some View {
        CelebrationCard(
            milestone: milestone,
            cigarettesAvoided: calculator.cigarettesAvoided(at: now),
            moneySaved: calculator.moneySaved(at: now)
        ) {
            guard let attempt = activeAttempt else { return }
            // Kaydı yazmak kartı kaldırıyor: `pendingCelebration` artık `nil` dönüyor.
            // `withAnimation` o kaldırmayı `.pop` geçişiyle oynatıyor.
            withAnimation(reduceMotion ? nil : DS.Motion.bouncy) {
                celebrationRecord = CelebrationRecord(quitDate: attempt.startDate, milestoneID: milestone.id)
            }
        }
    }

    /// İki kart: geniş yazıda yan yana sığmıyorsa alt alta geçiyor.
    ///
    /// `ViewThatFits` verdiğin seçenekleri sırayla dener ve **sığan ilkini** çizer.
    /// Elle `@Environment(\.dynamicTypeSize)` okuyup eşik koymaktan iyisi: eşik
    /// cihaza, dile ve içeriğin uzunluğuna göre değişir. Kararı ölçüme bırakıyoruz.
    private func statsRow(now: Date) -> some View {
        ViewThatFits(in: .horizontal) {
            glassGroup { HStack(spacing: DS.Space.md) { statCards(now: now) } }
            glassGroup { VStack(spacing: DS.Space.md) { statCards(now: now) } }
        }
    }

    /// iOS 26'da iki kartı tek cam gövdede toplar.
    ///
    /// `GlassEffectContainer` içindeki cam yüzeyler `spacing` mesafesinden
    /// yakınlaşınca birleşiyor — ayrı ayrı `.glassEffect()` uygulasaydın iki
    /// bağımsız cam parçası olurdu, aralarındaki boşluk kırılma yaratırdı.
    @ViewBuilder
    private func glassGroup<Content: View>(@ViewBuilder _ content: () -> Content) -> some View {
        if #available(iOS 26.0, *) {
            GlassEffectContainer(spacing: DS.Space.md) { content() }
        } else {
            content()
        }
    }

    @ViewBuilder
    private func statCards(now: Date) -> some View {
        StatCard(
            "Biriken",
            value: hasCountedUp ? calculator.moneySaved(at: now) : 0,
            format: .currency(code: Locale.current.currency?.identifier ?? "TRY")
                .precision(.fractionLength(0)),
            systemImage: "turkishlirasign.circle.fill",
            tone: .accent
        )
        StatCard(
            "İçilmeyen",
            value: hasCountedUp ? Double(calculator.cigarettesAvoided(at: now)) : 0,
            format: .number,
            systemImage: "nosign",
            tone: .craving
        )
    }

    private func milestonesCard(now: Date) -> some View {
        MilestonesCard(elapsed: calculator.elapsed(at: now)) {
            // Rota ekleme burada: bir değeri yola ekliyoruz, SwiftUI
            // `navigationDestination` eşleşmesini bulup ekranı kuruyor.
            Button("Tümü") {
                router.show(TodayRoute.allMilestones)
            }
            .font(.subheadline)
            .tint(.accentDefault)
            // Geçişin **kaynağı**: hedef ekran bu öğeden büyüyerek açılacak.
            .matchedTransitionSource(id: TodayRoute.allMilestones, in: namespace)
        }
    }

    private var airQualityEntry: some View {
        Button {
            router.show(TodayRoute.airQuality)
        } label: {
            HStack(spacing: DS.Space.sm) {
                IconTile("aqi.medium", tone: .air, size: .medium)
                VStack(alignment: .leading, spacing: DS.Space.threeXS) {
                    Text("Hava kalitesi")
                        .font(.headline)
                        .foregroundStyle(.labelPrimary)
                    Text("Bugün dışarısı nasıl?")
                        .font(.subheadline)
                        .foregroundStyle(.labelSecondary)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                Image(systemName: "chevron.right")
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(.labelTertiary)
                    .accessibilityHidden(true)
            }
            .padding(DS.Layout.cardPadding)
            .contentShape(.rect)
            .cardSurface()
            .matchedTransitionSource(id: TodayRoute.airQuality, in: namespace)
        }
        .buttonStyle(.pressable)
    }

    /// Sayıları 0'dan gerçek değerine bir kez kaydırır. Kısa bekleme şart: değer ilk
    /// kareden önce değişirse SwiftUI'ın "önceki" değeri olmaz, kayma görünmez.
    private func countUp() async {
        guard !hasCountedUp else { return }
        if !reduceMotion {
            try? await Task.sleep(for: .milliseconds(250))
        }
        hasCountedUp = true
    }

    private static var latestLogDescriptor: FetchDescriptor<CravingLog> {
        var descriptor = FetchDescriptor<CravingLog>(sortBy: [SortDescriptor(\.date, order: .reverse)])
        descriptor.fetchLimit = 1
        return descriptor
    }
}

// MARK: - Alt ekran

struct MilestonesView: View {
    @Query(sort: \QuitAttempt.startDate, order: .reverse)
    private var attempts: [QuitAttempt]
    let namespace: Namespace.ID

    var body: some View {
        TimelineView(.everyMinute) { context in
            let elapsed = elapsed(at: context.date)
            List(HealthMilestone.all) { milestone in
                MilestoneRow(milestone: milestone, state: milestone.state(elapsed: elapsed))
                    .padding(.vertical, DS.Space.twoXS)
            }
        }
        .navigationTitle("Kilometre Taşları")
        .navigationBarTitleDisplayMode(.inline)
        .navigationTransition(.zoom(sourceID: TodayRoute.allMilestones, in: namespace))
    }

    private func elapsed(at now: Date) -> TimeInterval {
        guard let start = attempts.first(where: \.isActive)?.startDate else { return 0 }
        return max(0, now.timeIntervalSince(start))
    }
}

#Preview {
    TodayTab()
        .environment(AppRouter())
        .modelContainer(SampleData.container)
}
