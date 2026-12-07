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
    }
}

// MARK: - Ana ekran

struct TodayView: View {
    @Environment(AppRouter.self) private var router
    @Environment(\.modelContext) private var modelContext

    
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

    @AppStorage(StorageKey.cigarettesPerDay) private var cigarettesPerDay = StorageDefault.cigarettesPerDay
    @AppStorage(StorageKey.cigarettesPerPack) private var cigarettesPerPack = StorageDefault.cigarettesPerPack
    @AppStorage(StorageKey.pricePerPack) private var pricePerPack = StorageDefault.pricePerPack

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
            VStack(spacing: 16) {
                // Saniyede bir yenilenen tek parça: büyük sayaç.
                TimelineView(.periodic(from: .now, by: 1)) { context in
                    counterCard(now: context.date)
                }

                // Dakikada bir yeterli: para ve sigara sayısı saniyede gözle
                // görülür şekilde değişmiyor. Gereksiz re-render = pil tüketimi.
                TimelineView(.everyMinute) { context in
                    VStack(spacing: 16) {
                        statsRow(now: context.date)
                        milestonesCard(now: context.date)
                    }
                }
                // Faz 9: bırakma günü fotoğrafı. Deneme `.task` içinde açılıyor, ilk
                // çizimde henüz olmayabilir.
                if let attempt = activeAttempt {
                    QuitPhotoCard(attempt: attempt)
                }

                MotivationCard()
                // // // // // // // // //
                Button {
                    router.show(TodayRoute.airQuality)
                } label: {
                    Label("Hava kalitesi", systemImage: "aqi.medium")
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 14)
                        .matchedTransitionSource(id: TodayRoute.airQuality, in: namespace)
                }
                .buttonStyle(.plain)
                .cardSurface()
            }
            .padding(.horizontal, 20)
            .padding(.top, 8)
            .padding(.bottom, 24)
        }
        .navigationTitle("Bugün")
        .background(Color(.systemGroupedBackground))
        // Hiç deneme yoksa bir tane aç — sayacın başlayabilmesi için gerekli.
        .task {
            if activeAttempt == nil {
                _ = QuitAttempt.activeOrNew(in: modelContext)
            }
        }
    }

    // MARK: - Parçalar

    private func counterCard(now: Date) -> some View {
        VStack(spacing: 6) {
            // `verbatim:` — marka adı çevrilmez. Literal bıraksaydık String Catalog
            // bunu çevrilecek bir metin sanıp listeye alırdı ve bir çevirmen
            // günün birinde "Dumansız" yazardı. Kasıtlı olarak dışarıda tutuyoruz.
            Text(verbatim: "Smokeless")
                .font(.subheadline)
                .foregroundStyle(.secondary)

            // Faz 7'ye kadar burada elle yazılmış bir `ElapsedFormatter` vardı: proje
            // yalnızca `en` bildiği için sistem biçimlendirmesi "12 days" üretiyordu.
            // `tr` desteklenen dil olunca o 40 satır gereksizleşti ve silindi.
            //
            // `maximumUnitCount: 2` → "12 gün 4 saat"; birimlerin adı, sırası ve
            // sıfır olanların gizlenmesi artık Foundation'ın işi.
            //
            // `Text`'e `String` veriyoruz, `LocalizedStringKey` değil — metin zaten
            // biçimlendirici tarafından yerelleştirilmiş halde geliyor.
            Text(
                Duration.seconds(calculator.elapsed(at: now)).formatted(
                    .units(
                        allowed: [.days, .hours, .minutes, .seconds],
                        width: .wide,
                        maximumUnitCount: 2
                    )
                )
            )
                // ⚠️ Burada `.system(size: 38, ...)` vardı — **sabit punto**.
                // Dynamic Type'ı sonuna kadar açınca üstündeki "Smokeless" etiketi
                // (`.subheadline`, ölçeklenen) sayaçtan daha büyük görünüyordu:
                // ekranın en önemli sayısı ölçeklenmeyen tek metindi, hiyerarşi
                // tersine dönüyordu.
                //
                // Metin stili tabanlı font (`.largeTitle`) kullanıcı ayarıyla
                // ölçekleniyor; `minimumScaleFactor` ise çok büyük puntolarda
                // satır kaydırmak yerine küçültüyor — "12 gün 6 saat" tek satırda
                // kalmalı, ikiye bölünürse sayaç olmaktan çıkıyor.
                .font(.system(.largeTitle, design: .rounded).weight(.bold))
                .lineLimit(1)
                .minimumScaleFactor(0.5)
                .monospacedDigit()
                // Rakamlar değişirken sayaç efekti verir.
                .contentTransition(.numericText())
                .animation(.snappy, value: calculator.elapsed(at: now))

            if let attempt = activeAttempt {
                Text("Son sigara: \(attempt.startDate.formatted(date: .abbreviated, time: .shortened))")
                    .font(.footnote)
                    .foregroundStyle(.tertiary)
            }
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 28)
        .cardSurface()
        // Üç ayrı metin ("Smokeless", süre, "Son sigara: ...") tek öğede toplanıyor.
        .accessibilityElement(children: .combine)
        // Ama birleşik hâli "Smokeless 12 gün 6 saat Son sigara 27 Ağustos" diye
        // okunurdu — marka adıyla başlayan anlamsız bir cümle. Etiketi biz veriyoruz.
        .accessibilityLabel("Sigarasız geçen süre")
        .accessibilityValue(
            Text(
                Duration.seconds(calculator.elapsed(at: now)).formatted(
                    .units(allowed: [.days, .hours, .minutes], width: .wide, maximumUnitCount: 2)
                )
            )
        )
    }

    /// İki kutu: geniş yazıda yan yana sığmıyorsa alt alta geçiyor.
    ///
    /// `ViewThatFits` verdiğin seçenekleri sırayla dener ve **sığan ilkini** çizer.
    /// Elle `@Environment(\.dynamicTypeSize)` okuyup eşik koymaktan iyisi: eşik
    /// cihaza, dile ve içeriğin uzunluğuna göre değişir — "₺918,75" ile "₺75,00"
    /// aynı puntoda farklı yer kaplıyor. Kararı ölçüme bırakıyoruz.
    private func statsRow(now: Date) -> some View {
        ViewThatFits(in: .horizontal) {
            glassGroup { HStack(spacing: 12) { statTiles(now: now) } }
            glassGroup { VStack(spacing: 12) { statTiles(now: now) } }
        }
    }
    
    /// iOS 26'da iki kutuyu tek cam gövdede toplar.
    ///
    /// `GlassEffectContainer` içindeki cam yüzeyler `spacing` mesafesinden
    /// yakınlaşınca birleşiyor — ayrı ayrı `.glassEffect()` uygulasaydın iki
    /// bağımsız cam parçası olurdu, aralarındaki boşluk kırılma yaratırdı.
    @ViewBuilder
    private func glassGroup<Content: View>(@ViewBuilder _ content: () -> Content) -> some View {
        if #available(iOS 26.0, *) {
            GlassEffectContainer(spacing: 12) { content() }
        } else {
            content()
        }
    }

    @ViewBuilder
    private func statTiles(now: Date) -> some View {
        StatTile(
            title: "Biriken",
            value: calculator.moneySaved(at: now)
                .formatted(.currency(code: Locale.current.currency?.identifier ?? "TRY")),
            systemImage: "turkishlirasign.circle.fill"
        )
        StatTile(
            title: "İçilmeyen",
            value: calculator.cigarettesAvoided(at: now).formatted(),
            systemImage: "nosign"
        )
    }

    private func milestonesCard(now: Date) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("Kilometre taşları")
                    .font(.headline)
                Spacer()
                // Rota ekleme burada: bir değeri yola ekliyoruz, SwiftUI
                // `navigationDestination` eşleşmesini bulup ekranı kuruyor.
                Button("Tümü") {
                    router.show(TodayRoute.allMilestones)
                }
                .font(.subheadline)
                // Geçişin **kaynağı**: hedef ekran bu öğeden büyüyerek açılacak.
                .matchedTransitionSource(id: TodayRoute.allMilestones, in: namespace)
            }

            if let next = calculator.nextMilestone(at: now) {
                VStack(alignment: .leading, spacing: 6) {
                    // `String(localized:)` ile önce çözüyoruz. Doğrudan
                    // `\(next.title)` yazmak `LocalizedStringResource`'u
                    // `LocalizedStringKey` içine gömmeye çalışır; çözülmüş metni
                    // `%@` olarak geçirmek hem derlenir hem katalogda tek anahtar
                    // bırakır: "Sıradaki: %@".
                    Text("Sıradaki: \(String(localized: next.title))")
                        .font(.subheadline.weight(.medium))
                    ProgressView(value: calculator.progressToNextMilestone(at: now))
                    Text(next.detail)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                .padding(.bottom, 30)
            }

            // Son geçilen üç taş, en yeniden eskiye.
            ForEach(calculator.reachedMilestones(at: now).suffix(3).reversed()) { milestone in
                MilestoneRow(milestone: milestone, isReached: true)
            }
        }
        .padding(16)
        .background(.background, in: .rect(cornerRadius: 20))
    }
}

// MARK: - Alt ekran

struct MilestonesView: View {
    @Query(sort: \QuitAttempt.startDate, order: .reverse)
    private var attempts: [QuitAttempt]
    let namespace: Namespace.ID


    private var elapsed: TimeInterval {
        guard let start = attempts.first(where: \.isActive)?.startDate else { return 0 }
        return max(0, Date.now.timeIntervalSince(start))
    }

    var body: some View {
        List(HealthMilestone.all) { milestone in
            MilestoneRow(milestone: milestone, isReached: milestone.after <= elapsed)
        }
        .navigationTitle("Kilometre Taşları")
        .navigationBarTitleDisplayMode(.inline)
        .navigationTransition(.zoom(sourceID: TodayRoute.allMilestones, in: namespace))
    }
}

// MARK: - Parçalar

private struct StatTile: View {
    let title: LocalizedStringKey
    let value: String
    let systemImage: String

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Image(systemName: systemImage)
                .foregroundStyle(.tint)
            Text(value)
                .font(.title3.weight(.semibold))
                .monospacedDigit()
                .contentTransition(.numericText())
                // "₺918,75" büyük puntoda kutuya sığmayıp ikiye bölünüyordu.
                .lineLimit(1)
                .minimumScaleFactor(0.6)
            Text(title)
                .font(.caption)
                .foregroundStyle(.secondary)
                // Etiket "İçilmey/en" diye kırpılıyordu; kırpmak yerine sarsın.
                .fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(16)
        .cardSurface()
        // VoiceOver için ikon + sayı + etiket üç ayrı öğe olarak okunuyordu.
        // `.combine` bunları tek öğede toplar: "Biriken, 918,75 ₺".
        .accessibilityElement(children: .combine)
    }
}

private struct MilestoneRow: View {
    let milestone: HealthMilestone
    let isReached: Bool

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: isReached ? "checkmark.circle.fill" : "circle")
                .foregroundStyle(isReached ? .green : .secondary)
            VStack(alignment: .leading, spacing: 2) {
                Text(milestone.title)
                    .font(.subheadline.weight(.medium))
                Text(milestone.detail)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            Spacer(minLength: 0)
        }
    }
}

#Preview {
    TodayTab()
        .environment(AppRouter())
        .modelContainer(SampleData.container)
}
