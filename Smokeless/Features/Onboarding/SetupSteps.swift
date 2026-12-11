//
//  SetupSteps.swift
//  Smokeless
//

import SwiftUI
import SwiftData

/// Kurulum adımlarının ortak iskeleti: ikon, "Adım 2 / 4", başlık, açıklama ve altında
/// adımın kendi içeriği. Kaydırılabilir; en büyük yazı boyutunda ve klavye açıkken de
/// her şeye ulaşılıyor.
///
/// İçerik bir `@ViewBuilder` closure'ı: `MilestonesCard`'daki "Tümü" düğmesi gibi,
/// iskelet içine ne konacağını bilmiyor, çağıran veriyor.
struct SetupStepLayout<Content: View>: View {
    let step: SetupStep
    let systemImage: String
    let tone: DS.Tone
    let title: LocalizedStringResource
    let message: LocalizedStringResource
    @ViewBuilder let content: () -> Content

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: DS.Space.xl) {
                VStack(alignment: .leading, spacing: DS.Space.sm) {
                    IconTile(systemImage, tone: tone, size: .large)
                    Text("Adım \(step.number) / \(SetupStep.allCases.count)")
                        .font(.roundedCaption)
                        .textCase(.uppercase)
                        .foregroundStyle(.labelSecondary)
                        // VoiceOver "2 / 4"ü "iki bölü dört" diye okuyabiliyor; açık bir
                        // cümle veriyoruz. (`textCase` bu etiketi de büyük harfe çeviriyor;
                        // erişilebilirlik ağacında "ADIM 1, TOPLAM 4" görünüyor.)
                        .accessibilityLabel("Adım \(step.number), toplam \(SetupStep.allCases.count)")
                    Text(title)
                        .font(.roundedTitle)
                        .foregroundStyle(.labelPrimary)
                        .accessibilityAddTraits(.isHeader)
                    Text(message)
                        .font(.body)
                        .foregroundStyle(.labelSecondary)
                }
                .fixedSize(horizontal: false, vertical: true)

                content()
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, DS.Layout.screenMargin)
            .padding(.vertical, DS.Space.md)
        }
        .scrollBounceBehavior(.basedOnSize)
        .scrollDismissesKeyboard(.interactively)
    }
}

// MARK: - 1. Bırakma zamanı

struct QuitDateStep: View {
    @Binding var date: Date

    var body: some View {
        SetupStepLayout(
            step: .quitDate,
            systemImage: "flag.fill",
            tone: .accent,
            title: "Ne zaman bıraktın?",
            message: "Sayaç bu andan itibaren işler. Bugün bırakıyorsan olduğu gibi bırak; sonra Ayarlar’dan değiştirebilirsin."
        ) {
            DatePicker(
                "Bırakma zamanı",
                selection: $date,
                in: ...Date.now,
                displayedComponents: [.date, .hourAndMinute]
            )
            .datePickerStyle(.graphical)
            .padding(DS.Space.sm)
            .background(.bgGroupedSecondary, in: .rect(cornerRadius: DS.Radius.lg))
        }
    }
}

// MARK: - 2. Alışkanlık

struct HabitStep: View {
    @Binding var draft: OnboardingDraft
    /// Odak `OnboardingView`'da: alan odaktayken alttaki ana düğme "Bitti" oluyor.
    var isEditingPrice: FocusState<Bool>.Binding

    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    var body: some View {
        SetupStepLayout(
            step: .habit,
            systemImage: "banknote.fill",
            tone: .milestone,
            title: "Ne kadar içiyordun?",
            message: "Bıraktığın gündeki tüketimin. İçmediğin sigaraları ve biriktirdiğin parayı buna göre sayarız."
        ) {
            VStack(spacing: 0) {
                Stepper(value: $draft.cigarettesPerDay, in: 1...80) {
                    countLabel("Günde", value: draft.cigarettesPerDay)
                }
                .padding(.vertical, DS.Space.sm)

                Divider()

                Stepper(value: $draft.cigarettesPerPack, in: 1...50) {
                    countLabel("Pakette", value: draft.cigarettesPerPack)
                }
                .padding(.vertical, DS.Space.sm)

                Divider()

                priceRow
                    .foregroundStyle(.labelPrimary)
                .frame(minHeight: DS.Size.hitTarget)
                .padding(.vertical, DS.Space.xs)
            }
            .padding(.horizontal, DS.Layout.cardPadding)
            .background(.bgGroupedSecondary, in: .rect(cornerRadius: DS.Radius.lg))

            savingCallout
        }
    }

    /// Etiket ve alan yan yana; erişilebilirlik boyutlarında alt alta. Yan yana
    /// kalınca AX5'te fiyat "₺100,..." diye kesiliyordu. `JournalView`'daki desen:
    /// `AnyLayout` iki dizilim arasında geçerken alanın kimliği (ve odağı) korunuyor.
    private var priceRow: some View {
        let isStacked = dynamicTypeSize.isAccessibilitySize
        let layout = isStacked
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: DS.Space.twoXS))
            : AnyLayout(HStackLayout(spacing: DS.Space.sm))
        return layout {
            // Alanın kendi başlığı VoiceOver'a "Paket fiyatı" diyor; görünen etiket
            // ikinci kez okunmasın.
            Text("Paket fiyatı")
                .accessibilityHidden(true)
            TextField("Paket fiyatı", value: $draft.pricePerPack, format: .currency(code: Self.currencyCode))
                .keyboardType(.decimalPad)
                .multilineTextAlignment(isStacked ? .leading : .trailing)
                .focused(isEditingPrice)
        }
    }

    /// Değerler değiştikçe güncellenen motivasyon: bu alışkanlığın bir yılı.
    private var savingCallout: some View {
        HStack(spacing: DS.Space.sm) {
            IconTile("sparkles", tone: .accent, size: .medium)
            VStack(alignment: .leading, spacing: DS.Space.threeXS) {
                Text("Bir yılda biriktireceğin")
                    .font(.subheadline)
                    .foregroundStyle(.labelSecondary)
                Text(draft.yearlySaving, format: .currency(code: Self.currencyCode).precision(.fractionLength(0)))
                    .font(.roundedStat)
                    .foregroundStyle(.accentOnSubtle)
                    .numericRoll(draft.yearlySaving)
            }
            Spacer(minLength: 0)
        }
        .padding(DS.Layout.cardPadding)
        .background(.accentSubtle, in: .rect(cornerRadius: DS.Radius.lg))
        .accessibilityElement(children: .combine)
    }

    /// Ayarlar'daki stepper satırıyla aynı düzen: büyük yazıda sayı başlığın altına iniyor.
    private func countLabel(_ title: LocalizedStringKey, value: Int) -> some View {
        let count = Text("\(value) sigara")
            .foregroundStyle(.labelSecondary)
            .monospacedDigit()
        return ViewThatFits(in: .horizontal) {
            HStack {
                Text(title).foregroundStyle(.labelPrimary)
                Spacer(minLength: DS.Space.xs)
                count
            }
            VStack(alignment: .leading, spacing: DS.Space.twoXS) {
                Text(title).foregroundStyle(.labelPrimary)
                count
            }
        }
    }

    private static var currencyCode: String {
        Locale.current.currency?.identifier ?? "TRY"
    }
}

// MARK: - 3. Sigara geçmişi

/// "Ne zamandır içiyordun?" radio butonlarla (Faz 11 Parça 5). Seçim değiştikçe Pofi'nin
/// başlangıç rengi önizlemede değişiyor (renk geçişi `Pofi`'nin içinde): Bugün'deki yüzen
/// butonda bu renkten başlayıp her kilometre taşında biraz daha açılacak.
struct SmokingHistoryStep: View {
    @Binding var history: SmokingHistory

    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    var body: some View {
        SetupStepLayout(
            step: .smokingHistory,
            systemImage: "hourglass",
            tone: .air,
            title: "Ne zamandır içiyordun?",
            message: "En yakın seçeneği seç. Pofi buna göre biraz isli başlayacak; geçtiğin her kilometre taşında rengi biraz daha açılacak."
        ) {
            // Süs; büyük yazıda yerini seçeneklere bırakıyor.
            if !dynamicTypeSize.isAccessibilitySize {
                Pofi(size: 120, soot: history.initialSoot)
                    .frame(maxWidth: .infinity)
            }
            RadioGroup(SmokingHistory.allCases, selection: $history) { $0.title }
        }
    }
}

// MARK: - 4. Fotoğraf

/// Bugün ekranındaki fotoğraf kartının kendisi: seçme, kamera, küçültme ve kaydetme
/// orada hazır (Faz 9). Burada yeniden yazmak yerine kartı olduğu gibi kullanıyoruz.
struct PhotoStep: View {
    let attempt: QuitAttempt?

    var body: some View {
        SetupStepLayout(
            step: .photo,
            systemImage: "camera.fill",
            tone: .journal,
            title: "Bu günü sakla",
            message: "İstek geldiğinde neden başladığını hatırlatan bir fotoğraf seç. İstersen sonra Bugün ekranından da ekleyebilirsin."
        ) {
            if let attempt {
                QuitPhotoCard(attempt: attempt)
            }
        }
    }
}

// MARK: - 5. Bildirimler

struct NotificationStep: View {
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    var body: some View {
        SetupStepLayout(
            step: .notifications,
            systemImage: "bell.fill",
            tone: .milestone,
            title: "Kilometre taşlarını kaçırma",
            message: "Vücudun bir sonraki eşiğe ulaştığında haber verelim. İzin yalnızca “Bildirimleri aç” dersen istenir; günlük hatırlatıcıyı Ayarlar’dan açabilirsin."
        ) {
            // Süs; büyük yazıda yerini metne bırakıyor.
            if !dynamicTypeSize.isAccessibilitySize {
                Pofi(mood: .celebrate, size: 160)
                    .frame(maxWidth: .infinity)
                    .padding(.top, DS.Space.md)
            }
        }
    }
}

#Preview("Alışkanlık") {
    @Previewable @State var draft = OnboardingDraft(quitDate: .now)
    @Previewable @FocusState var isEditing: Bool
    HabitStep(draft: $draft, isEditingPrice: $isEditing)
        .background(.bgGrouped)
}

#Preview("Bırakma zamanı") {
    @Previewable @State var date = Date.now
    QuitDateStep(date: $date)
        .background(.bgGrouped)
}

#Preview("Sigara geçmişi") {
    @Previewable @State var history = SmokingHistory.fiveYears
    SmokingHistoryStep(history: $history)
        .background(.bgGrouped)
}
