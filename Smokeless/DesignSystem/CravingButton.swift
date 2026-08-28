//
//  CravingButton.swift
//  Smokeless
//

import SwiftUI

/// "İstek geldi" butonu. iOS 26'da sekme çubuğunun bottom accessory'sinde,
/// daha eski sürümlerde ekranın altında yüzen bir buton olarak görünür.
struct CravingButton: View {
    /// iOS 26'nın accessory alanı kendi zeminini çiziyor; eski sürümlerde zemini
    /// biz koyuyoruz.
    var showsBackground: Bool = false
    var action: () -> Void

    var body: some View {
        Button(action: action) {
            Label("İstek geldi", systemImage: "bolt.heart.fill")
                .font(.subheadline.weight(.semibold))
                .frame(maxWidth: .infinity)
                .padding(.vertical, showsBackground ? 14 : 10)
                .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .foregroundStyle(.tint)
        .background {
            if showsBackground {
                Capsule()
                    .fill(.regularMaterial)
                    .shadow(color: .black.opacity(0.15), radius: 10, y: 4)
            }
        }
    }
}

#Preview("Accessory (iOS 26)") {
    CravingButton {}
}

#Preview("Yüzen buton (iOS 18)") {
    CravingButton(showsBackground: true) {}
        .padding()
}
