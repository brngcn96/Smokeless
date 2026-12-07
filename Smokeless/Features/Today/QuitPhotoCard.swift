//
//  QuitPhotoCard.swift
//  Smokeless
//
//  Created by Baran Göcen on 7.12.2026.
//

import SwiftUI
import PhotosUI
import SwiftData

/// Bugün ekranındaki bırakma günü fotoğrafı kartı.
///
/// Fotoğraf yokken bir ekleme çağrısı, varken fotoğrafın kendisi; altında hep
/// "Yola başladığın günü unutma". Fotoğraf galeriden (`PhotosPicker`) ya da cihazda
/// kamera varsa kameradan (`CameraPicker`) geliyor, `PhotoProcessor` küçültüyor ve
/// denemenin `photo` alanına yazılıyor.
///
/// ViewModel yok (Faz 9 kararı): kalıcı veri `attempt` modelinde, mantık
/// `PhotoProcessor`'da. Buradaki `@State`'ler yalnızca bu kartın geçici hali.
struct QuitPhotoCard: View {

    /// Süren deneme. `@Model` sınıfları `Observable`: `attempt.photo` değişince kart
    /// kendiliğinden yeniden çiziliyor, `@Bindable` ya da `@ObservedObject` gerekmiyor.
    let attempt: QuitAttempt

    /// Galeride seçilen öğe. Seçim değişince yükleme başlıyor.
    @State private var pickerItem: PhotosPickerItem?
    @State private var isShowingLibrary = false
    @State private var isShowingCamera = false
    @State private var isConfirmingRemoval = false
    @State private var isProcessing = false
    @State private var isShowingError = false

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            if let image = photoImage {
                image
                    .resizable()
                    .scaledToFill()
                    .frame(maxWidth: .infinity)
                    .frame(height: 220)
                    .clipShape(.rect(cornerRadius: 14))
                    .accessibilityLabel("Bırakma günü fotoğrafı")
            } else {
                emptyState
            }

            HStack(alignment: .firstTextBaseline) {
                Text("Yola başladığın günü unutma")
                    .font(.headline)
                Spacer(minLength: 8)
                if attempt.photo != nil {
                    optionsMenu {
                        Image(systemName: "ellipsis.circle")
                            .font(.title3)
                    }
                    .accessibilityLabel("Fotoğraf seçenekleri")
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(16)
        .background(.background, in: .rect(cornerRadius: 20))
        .overlay {
            if isProcessing {
                ProgressView()
                    .controlSize(.large)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .background(.ultraThinMaterial, in: .rect(cornerRadius: 20))
            }
        }
        .animation(.snappy, value: attempt.photo)
        // Galeri. Sistem seçicisi yalnızca seçilen fotoğrafı veriyor, kütüphanenin
        // tamamına erişim istemiyor; o yüzden izin metni gerekmiyor.
        //
        // `.current`: fotoğrafı olduğu gibi (çoğunlukla HEIC) ver. `.compatible`
        // önce JPEG'e çevirirdi; `PhotoProcessor` zaten çevireceği için boşuna iş.
        .photosPicker(
            isPresented: $isShowingLibrary,
            selection: $pickerItem,
            matching: .images,
            preferredItemEncoding: .current
        )
        .onChange(of: pickerItem) { _, item in
            guard let item else { return }
            Task { await importFromLibrary(item) }
        }
        // Kamera tam ekran açılıyor; sheet olarak açılınca deklanşör alanı kırpılır.
        .fullScreenCover(isPresented: $isShowingCamera) {
            CameraPicker(
                onCapture: { data in
                    isShowingCamera = false
                    Task { await save(data) }
                },
                onCancel: { isShowingCamera = false }
            )
            .ignoresSafeArea()
        }
        .confirmationDialog(
            "Fotoğraf kaldırılsın mı?",
            isPresented: $isConfirmingRemoval,
            titleVisibility: .visible
        ) {
            Button("Kaldır", role: .destructive) {
                attempt.photo = nil
            }
        } message: {
            Text("Bu deneme için seçtiğin fotoğraf silinir. Galerideki asıl fotoğrafa dokunulmaz.")
        }
        .alert("Fotoğraf eklenemedi", isPresented: $isShowingError) {
            Button("Tamam", role: .cancel) {}
        } message: {
            Text("Seçilen dosya okunamadı. Başka bir fotoğraf dene.")
        }
    }

    // MARK: - Parçalar

    /// Kayıtlı fotoğraf. `UIImage(data:)` görüntüyü hemen çözmüyor, ilk çizimde
    /// çözüyor; veri `PhotoProcessor`'dan geçtiği için en fazla 1600 piksel.
    private var photoImage: Image? {
        guard let data = attempt.photo, let image = UIImage(data: data) else { return nil }
        return Image(uiImage: image)
    }

    /// Fotoğraf yokken: ne işe yaradığını anlatan çağrı ve seçenekler.
    private var emptyState: some View {
        optionsMenu {
            VStack(spacing: 8) {
                Image(systemName: "photo.badge.plus")
                    .font(.largeTitle)
                Text("Bıraktığın günün bir fotoğrafını ekle")
                    .font(.subheadline)
                    .multilineTextAlignment(.center)
            }
            .foregroundStyle(.tint)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 32)
            .background(.tint.opacity(0.08), in: .rect(cornerRadius: 14))
        }
        .buttonStyle(.plain)
    }

    /// Galeri, kamera (varsa) ve fotoğraf varken kaldırma. Boş halde ve "…"
    /// düğmesinde aynı menü; yalnızca görünüşü farklı.
    private func optionsMenu(@ViewBuilder label: () -> some View) -> some View {
        Menu {
            Button("Galeriden seç", systemImage: "photo.on.rectangle") {
                isShowingLibrary = true
            }
            if CameraPicker.isAvailable {
                Button("Fotoğraf çek", systemImage: "camera") {
                    isShowingCamera = true
                }
            }
            if attempt.photo != nil {
                Button("Fotoğrafı kaldır", systemImage: "trash", role: .destructive) {
                    isConfirmingRemoval = true
                }
            }
        } label: {
            label()
        }
        .disabled(isProcessing)
    }

    // MARK: - İşlemler

    /// Galeriden seçilen öğenin baytlarını alıp kaydeder.
    private func importFromLibrary(_ item: PhotosPickerItem) async {
        // Aynı fotoğraf yeniden seçilebilsin diye seçim sıfırlanıyor; yoksa değer
        // değişmediği için `onChange` ikinci seferde tetiklenmezdi.
        defer { pickerItem = nil }
        do {
            guard let data = try await item.loadTransferable(type: Data.self) else {
                isShowingError = true
                return
            }
            await save(data)
        } catch {
            isShowingError = true
        }
    }

    /// Ham fotoğrafı küçültüp denemeye yazar. Küçültme arka planda
    /// (`@concurrent`); `attempt`'e yazmak ana thread'de, çünkü bu fonksiyon
    /// view'ın actor'ünde (`MainActor`) koşuyor.
    private func save(_ data: Data) async {
        isProcessing = true
        defer { isProcessing = false }
        do {
            attempt.photo = try await PhotoProcessor.prepare(data)
        } catch {
            isShowingError = true
        }
    }
}

// MARK: - Önizleme

#Preview("Fotoğrafsız") {
    QuitPhotoCard(attempt: QuitAttempt())
        .padding()
        .background(Color(.systemGroupedBackground))
        .modelContainer(SampleData.container)
}
