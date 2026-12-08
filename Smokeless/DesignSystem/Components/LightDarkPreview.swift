//
//  LightDarkPreview.swift
//  Smokeless
//

import SwiftUI

/// Önizlemelerde bileşeni Light ve Dark'ta alt alta gösterir; ikisini ayrı ayrı
/// açmaya gerek kalmaz. Zemin ekranlardaki gibi `bgGrouped`.
///
/// `.environment(\.colorScheme, …)` dıştan uygulandığı için içerideki her şey,
/// zemin ve token renkleri dahil, o modda çözülüyor.
struct LightDarkPreview<Content: View>: View {
    @ViewBuilder var content: () -> Content

    var body: some View {
        VStack(spacing: 0) {
            panel(.light)
            panel(.dark)
        }
    }

    private func panel(_ scheme: ColorScheme) -> some View {
        content()
            .padding(DS.Layout.screenMargin)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(.bgGrouped)
            .environment(\.colorScheme, scheme)
    }
}
