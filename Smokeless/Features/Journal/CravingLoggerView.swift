//
//  CravingLoggerView.swift
//  Smokeless
//

import SwiftUI
import SwiftData

/// "İstek geldi" formu. Uygulamanın her yerinden, tab bar üstündeki butonla açılıyor.
struct CravingLoggerView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext

    /// Form durumu tek bir `struct`'ta. Alan başına ayrı `@State` yazmak yerine
    /// taslağı bütün olarak tutmak, doğrulamayı ve testi tek yerde topluyor.
    @State private var draft = CravingDraft()
    @State private var errorMessage: LocalizedStringResource?

    var body: some View {
        NavigationStack {
            Form {
                intensitySection
                triggerSection
                outcomeSection
                noteSection

                if let errorMessage {
                    Section {
                        Label {
                            Text(errorMessage)
                        } icon: {
                            Image(systemName: "exclamationmark.triangle.fill")
                        }
                        .foregroundStyle(.red)
                        .font(.footnote)
                    }
                }
            }
            .navigationTitle("İstek geldi")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Vazgeç") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Kaydet", action: save)
                }
            }
        }
        // Sheet'in ekranın yarısında açılması. `.medium`/`.large` detent'leri
        // UIKit'teki `UISheetPresentationController.Detent` ile aynı şey.
        .presentationDetents([.medium, .large])
    }

    // MARK: - Bölümler

    private var intensitySection: some View {
        Section("Ne kadar güçlü?") {
            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    Text("Şiddet")
                    Spacer()
                    Text("\(draft.intensity) / 10")
                        .font(.headline.monospacedDigit())
                        .foregroundStyle(.tint)
                        .contentTransition(.numericText())
                }

                // `Slider` `Double` istiyor, modelimiz `Int` tutuyor. Aradaki
                // dönüşümü yine elle kurulmuş bir `Binding` yapıyor — `SettingsView`'daki
                // `Date` köprüsüyle aynı teknik, farklı sebep.
                Slider(
                    value: Binding(
                        get: { Double(draft.intensity) },
                        set: { draft.intensity = Int($0.rounded()) }
                    ),
                    in: 1...10,
                    step: 1
                )
            }
            .animation(.snappy, value: draft.intensity)
        }
    }

    private var triggerSection: some View {
        Section("Ne tetikledi?") {
            Picker("Tetikleyici", selection: $draft.trigger) {
                ForEach(CravingTrigger.allCases) { trigger in
                    Label {
                        Text(trigger.title)
                    } icon: {
                        Image(systemName: trigger.systemImage)
                    }
                    .tag(trigger)
                }
            }
        }
    }

    private var outcomeSection: some View {
        Section("Sonuç") {
            Picker("Sonuç", selection: $draft.resisted) {
                Text("Direndim").tag(true)
                Text("İçtim").tag(false)
            }
            .pickerStyle(.segmented)
        }
    }

    private var noteSection: some View {
        Section("Not") {
            TextField("İstersen birkaç kelime…", text: $draft.note, axis: .vertical)
                .lineLimit(2...5)
        }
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

            dismiss()
        } catch {
            // Typed throws'un kazancı burada görünüyor: `error` doğrudan
            // `CravingDraftError` tipinde. `as? CravingDraftError` yazmıyoruz,
            // ve derleyici başka bir hata tipinin buraya düşemeyeceğini biliyor.
            errorMessage = error.message
        }
    }
}

#Preview {
    Text("Arka plan")
        .sheet(isPresented: .constant(true)) {
            CravingLoggerView()
                .modelContainer(SampleData.container)
        }
}
