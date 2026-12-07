//
//  CameraPicker.swift
//  Smokeless
//
//  Created by Baran Göcen on 7.12.2026.
//

import SwiftUI
import UIKit

/// Kamerayla fotoğraf çekme ekranı: UIKit'in `UIImagePickerController`'ı, SwiftUI'a
/// sarılmış hali.
///
/// Neden UIKit: SwiftUI'da galeri için `PhotosPicker` var, kamera için bir karşılık
/// yok (iOS 27 SDK'da da yok). Eksik kalan UIKit parçası
/// `UIViewControllerRepresentable` ile SwiftUI'a köprüleniyor:
///   • `makeUIViewController` → controller bir kez kuruluyor (`viewDidLoad` yerine)
///   • `updateUIViewController` → SwiftUI tarafındaki değerler değişince çağrılıyor;
///     burada aktaracak bir şey yok
///   • `makeCoordinator` → UIKit'in delegate'i olacak nesne
///
/// Sonuç iki closure ile bildiriliyor; ekranı kapatmak (`isPresented = false`)
/// çağıranın işi. `@Environment(\.dismiss)` da kullanılabilirdi, ama closure'lar
/// Coordinator'ı ekran olmadan test etmeyi sağlıyor.
///
/// Gerekli izin metni: Info'da `NSCameraUsageDescription` ("Privacy - Camera Usage
/// Description"). Yoksa kamera açılırken uygulama kapanır.
struct CameraPicker: UIViewControllerRepresentable {

    /// Çekilen fotoğraf, JPEG verisi olarak. Küçültme `PhotoProcessor`'ın işi.
    let onCapture: (Data) -> Void

    /// Kullanıcı vazgeçti ya da fotoğraf alınamadı.
    let onCancel: () -> Void

    /// Cihazda kullanılabilir bir kamera var mı. Simülatörde yok; o zaman kamera
    /// seçeneği hiç gösterilmiyor (açmaya çalışmak exception atar).
    static var isAvailable: Bool {
        UIImagePickerController.isSourceTypeAvailable(.camera)
    }

    func makeUIViewController(context: Context) -> UIImagePickerController {
        let picker = UIImagePickerController()
        picker.sourceType = .camera
        picker.cameraCaptureMode = .photo
        picker.delegate = context.coordinator
        return picker
    }

    func updateUIViewController(_ picker: UIImagePickerController, context: Context) {}

    func makeCoordinator() -> Coordinator {
        Coordinator(onCapture: onCapture, onCancel: onCancel)
    }

    // MARK: - Coordinator

    /// UIKit'in delegate'i. SwiftUI view'ı bir `struct` ve her çizimde yeniden
    /// kuruluyor; delegate ise yaşayan bir nesne olmalı (picker onu `weak` tutuyor).
    /// SwiftUI Coordinator'ı bir kez kurup view yaşadıkça saklıyor.
    ///
    /// `UINavigationControllerDelegate` uyumu zorunlu: `UIImagePickerController` bir
    /// navigation controller ve `delegate` property'si iki protokolü birden istiyor.
    final class Coordinator: NSObject, UIImagePickerControllerDelegate, UINavigationControllerDelegate {

        private let onCapture: (Data) -> Void
        private let onCancel: () -> Void

        init(onCapture: @escaping (Data) -> Void, onCancel: @escaping () -> Void) {
            self.onCapture = onCapture
            self.onCancel = onCancel
        }

        func imagePickerController(
            _ picker: UIImagePickerController,
            didFinishPickingMediaWithInfo info: [UIImagePickerController.InfoKey: Any]
        ) {
            // Kamera `UIImage` veriyor. En yüksek kalitede JPEG'e çevirip veriyoruz;
            // yön bilgisi (`imageOrientation`) EXIF olarak dosyada kalıyor,
            // `PhotoProcessor` pikselleri buna göre çeviriyor.
            //
            // Bedeli: çevirme ana thread'de, 12 MP için cihazda kısa bir an.
            // Kullanıcı bu sırada "Fotoğrafı Kullan"a basmış ve ekran kapanıyor;
            // fark edilmiyor.
            guard let image = info[.originalImage] as? UIImage,
                  let data = image.jpegData(compressionQuality: 1)
            else {
                onCancel()
                return
            }
            onCapture(data)
        }

        func imagePickerControllerDidCancel(_ picker: UIImagePickerController) {
            onCancel()
        }
    }
}
