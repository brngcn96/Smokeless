//
//  CravingButton.swift
//  Smokeless
//

import SwiftUI

/// "İstek geldi" butonu: Figma › Navigation › Craving Button. Uygulamanın imza
/// eylemi. iOS 26'da sekme çubuğunun bottom accessory'sinde (zemini sistem çiziyor),
/// daha eski sürümlerde ekranın altında yüzen kapsül.
///
/// Rengi `featureCravingDefault`: turuncu, kırmızı değil; istek bir hata değil.
struct CravingButton: View {
    /// iOS 26'nın accessory alanı kendi zeminini çiziyor; eski sürümlerde zemini
    /// biz koyuyoruz.
    var showsBackground: Bool = false
    var action: () -> Void

    var body: some View {
        Button(action: action) {
            Label("İstek geldi", systemImage: "bolt.heart.fill")
                .font(.subheadline.weight(.semibold))
                // Figma'da ikon 20 pt, yazı 15 pt.
                .imageScale(.large)
                .foregroundStyle(.featureCravingDefault)
                // Tab bar ve accessory alanı sabit yükseklikte; sistemin kendi tab
                // etiketleri de bir noktadan sonra büyümüyor. AX5'te yazı kapsülden
                // taşıyordu. Üst sınır AX2: hâlâ belirgin şekilde büyük ama sığıyor.
                .dynamicTypeSize(...DynamicTypeSize.accessibility2)
                .frame(maxWidth: .infinity)
                .padding(.vertical, showsBackground ? Self.floatingPadding : Self.accessoryPadding)
                .background {
                    if showsBackground {
                        Capsule()
                            .fill(.regularMaterial)
                            .elevation(.floating)
                    }
                }
        }
        // Basınca kapsülüyle birlikte hafifçe küçülür.
        .buttonStyle(.pressable)
    }

    /// Figma'daki dikey boşluklar: yüzen kapsül 14, accessory 10.
    private static let floatingPadding: CGFloat = 14
    private static let accessoryPadding: CGFloat = 10
}

#Preview("Accessory (iOS 26)") {
    LightDarkPreview {
        CravingButton {}
    }
}

#Preview("Yüzen buton (iOS 18)") {
    LightDarkPreview {
        CravingButton(showsBackground: true) {}
    }
}
