//
//  CravingLoggerView.swift
//  Smokeless
//

import SwiftUI
import SwiftData

/// "İstek geldi" akışı. Uygulamanın her yerinden, tab bar üstündeki butonla açılıyor.
///
/// Üç adım, tek sheet: isteğe bağlı nefes → form → tepki. Adım bir enum'da; sheet'in
/// içeriği ona göre değişiyor (`switch`), geçişler `transition` ile.
struct CravingLoggerView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    enum Step: Equatable {
        case breathing
        case form
        case done(CravingOutcome)

        var isDone: Bool {
            if case .done = self { true } else { false }
        }
    }

    @State private var step: Step = .breathing

    /// Form durumu tek bir `struct`'ta. Alan başına ayrı `@State` yazmak yerine
    /// taslağı bütün olarak tutmak, doğrulamayı ve testi tek yerde topluyor.
    @State private var draft = CravingDraft()
    @State private var errorMessage: LocalizedStringResource?

    var body: some View {
        NavigationStack {
            ZStack {
                switch step {
                case .breathing:
                    BreathingStep { show(.form) }
                        .transition(.opacity)
                case .form:
                    form
                        .transition(.rise)
                case .done(let outcome):
                    CravingResultView(outcome: outcome) { dismiss() }
                        .transition(.opacity)
                }
            }
            .background(.bgGrouped)
            .navigationTitle("İstek geldi")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { toolbar }
        }
        .presentationDetents([.large])
        // Kaydedildikten sonra aşağı çekip kapatmak da "Tamam" demek; sorun yok.
        // Ama formun ortasında yanlışlıkla kapanmasın.
        .interactiveDismissDisabled(step == .form && draft != CravingDraft())
    }

    @ToolbarContentBuilder
    private var toolbar: some ToolbarContent {
        // Son adımda yalnızca "Tamam" var; geri dönülecek bir şey kalmadı.
        if !step.isDone {
            ToolbarItem(placement: .cancellationAction) {
                Button("Vazgeç") { dismiss() }
            }
        }
        if step == .form {
            ToolbarItem(placement: .confirmationAction) {
                Button("Kaydet", action: save)
                    .fontWeight(.semibold)
            }
        }
    }

    private func show(_ next: Step) {
        withAnimation(DS.Motion.smooth) { step = next }
    }

    // MARK: - Form

    private var form: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Self.sectionSpacing) {
                section("Ne kadar güçlü?") {
                    HStack(alignment: .center, spacing: DS.Space.md) {
                        // Pofi şiddete tepki veriyor; anlamı slider taşıyor, o süs.
                        // Erişilebilirlik boyutlarında yerini yazıya bırakıyor.
                        if !dynamicTypeSize.isAccessibilitySize {
                            Pofi(mood: .forIntensity(draft.intensity), size: 64)
                        }
                        IntensitySlider(value: $draft.intensity)
                    }
                    .padding(DS.Layout.cardPadding)
                    .background(.bgGroupedSecondary, in: .rect(cornerRadius: DS.Radius.lg))
                }

                section("Ne tetikledi?") {
                    FlowLayout {
                        ForEach(CravingTrigger.allCases) { trigger in
                            Chip(trigger.title, systemImage: trigger.systemImage, tone: .craving,
                                 isSelected: draft.trigger == trigger) {
                                draft.trigger = trigger
                            }
                        }
                    }
                }

                section("Sonuç") {
                    // Büyük yazıda iki buton yan yana sığmıyor; alt alta geçiyorlar.
                    let outcomeLayout = dynamicTypeSize.isAccessibilitySize
                        ? AnyLayout(VStackLayout(spacing: DS.Space.sm))
                        : AnyLayout(HStackLayout(spacing: DS.Space.sm))
                    outcomeLayout {
                        outcomeButton("Direndim", systemImage: "checkmark.shield.fill", resisted: true)
                        outcomeButton("İçtim", systemImage: "flame.fill", resisted: false)
                    }
                    Text("“İçtim” de bir kayıttır; seriyi sıfırlamaz, örüntüyü görmene yardım eder.")
                        .font(.footnote)
                        .foregroundStyle(.labelSecondary)
                        .fixedSize(horizontal: false, vertical: true)
                }

                section("Not") {
                    TextField("İstersen birkaç kelime…", text: $draft.note, axis: .vertical)
                        .lineLimit(3...6)
                        .padding(.horizontal, DS.Layout.cardPadding)
                        .padding(.vertical, 14)
                        .background(.bgGroupedSecondary, in: .rect(cornerRadius: DS.Radius.lg))
                }

                if let errorMessage {
                    Label {
                        Text(errorMessage)
                    } icon: {
                        Image(systemName: "exclamationmark.triangle.fill")
                    }
                    .font(.footnote)
                    .foregroundStyle(.statusDanger)
                    .transition(.opacity)
                }
            }
            .padding(.horizontal, DS.Layout.screenMargin)
            .padding(.top, DS.Space.xs)
            .padding(.bottom, DS.Space.xl)
        }
        .scrollDismissesKeyboard(.interactively)
    }

    /// Başlıklı bölüm. Başlık VoiceOver'da "başlık" olarak okunuyor; rotor'la
    /// bölümden bölüme atlanabiliyor.
    private func section(_ title: LocalizedStringResource, @ViewBuilder content: () -> some View) -> some View {
        VStack(alignment: .leading, spacing: DS.Space.xs) {
            Text(title)
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(.labelSecondary)
                .accessibilityAddTraits(.isHeader)
            content()
        }
    }

    /// Seçili olan tonlu, diğeri gri. İkisi de büyük, eşit genişlikte.
    private func outcomeButton(_ title: LocalizedStringResource, systemImage: String, resisted: Bool) -> some View {
        let isSelected = draft.resisted == resisted
        return Button {
            draft.resisted = resisted
        } label: {
            Label {
                Text(title)
            } icon: {
                Image(systemName: systemImage)
            }
            .frame(maxWidth: .infinity)
        }
        .buttonStyle(isSelected ? .tinted : .gray)
        .controlSize(.large)
        .animation(DS.Motion.snappy, value: isSelected)
        .sensoryFeedback(.chipToggle, trigger: isSelected) { _, selected in selected }
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }

    // MARK: - Kaydetme

    private func save() {
        do {
            let log = try draft.makeLog()

            // Kaydı süren denemeye bağlıyoruz; ters ilişki kendiliğinden doluyor.
            log.attempt = QuitAttempt.activeOrNew(in: modelContext)
            modelContext.insert(log)

            // Genelde `save()` gerekmiyor — SwiftData kendisi hallediyor. Burada
            // bilerek çağırıyoruz: kayıt diske yazılana kadar `persistentModelID`
            // **geçici (temporary)** bir kimlik taşıyor. Liste o geçici kimliği
            // navigasyon rotasına koyarsa, kayıt kaydedilip kalıcı kimliğe geçtiğinde
            // rota artık hiçbir şeye çözülmüyor.
            try? modelContext.save()

            show(.done(CravingOutcome(resisted: log.resisted)))
        } catch {
            // Typed throws'un kazancı burada görünüyor: `error` doğrudan
            // `CravingDraftError` tipinde. `as? CravingDraftError` yazmıyoruz,
            // ve derleyici başka bir hata tipinin buraya düşemeyeceğini biliyor.
            withAnimation(DS.Motion.snappy) { errorMessage = error.message }
        }
    }

    private static let sectionSpacing: CGFloat = 22
}

#Preview {
    Text("Arka plan")
        .sheet(isPresented: .constant(true)) {
            CravingLoggerView()
                .modelContainer(SampleData.container)
        }
}
