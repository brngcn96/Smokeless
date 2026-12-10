//
//  Dialog.swift
//  Smokeless
//

import SwiftUI
import Accessibility

/// Ortada açılan pencere: örtü (`bgScrim`), ortada kart (`bgGroupedSecondary`, köşe `xl`,
/// `overlay` gölgesi) ve sağ üstte çarpı. Faz 11 Parça 5'te koddan eklendi (Figma'da
/// karşılığı yok). Kısa, tek konulu içerik için; form ya da uzun liste için sheet.
///
/// Sistem ortada açılan pencereyi yalnızca `alert` olarak veriyor: başlık, metin ve
/// düğmeler, kendi içeriğimiz yok. O yüzden katmanı biz kuruyoruz (tanıtım katmanıyla aynı
/// desen, `RootView`). Ekranın tamamını, sekme çubuğu dahil örtsün diye sekme görünümüne
/// uygulanıyor:
///
/// ```swift
/// TabView { ... }
///     .modalDialog(isPresented: $router.isShowingRecovery) { RecoveryDialog() }
/// ```
///
/// Kapatmanın üç yolu: çarpı, örtüye dokunmak, VoiceOver'da iki parmakla "Z" çizmek
/// (escape); donanım klavyesinde Esc. Açıkken arkadaki içerik VoiceOver'dan gizli, odak
/// kartta. Büyük yazıda içerik sığmazsa kart kendi içinde kayıyor.
extension View {
    func modalDialog<DialogContent: View>(
        isPresented: Binding<Bool>,
        @ViewBuilder content: @escaping () -> DialogContent
    ) -> some View {
        modifier(ModalDialogModifier(isPresented: isPresented, dialogContent: content))
    }
}

private struct ModalDialogModifier<DialogContent: View>: ViewModifier {
    @Binding var isPresented: Bool
    let dialogContent: () -> DialogContent

    func body(content: Content) -> some View {
        content
            // Bir sunum (presentation) değil, katman: `fullScreenCover`'da sistemin
            // yaptığını burada biz yapıyoruz, arkadaki her şeyi VoiceOver'dan gizliyoruz.
            //
            // `.accessibilityHidden(isPresented)` değil: kapalıyken `false` yazıp içerideki
            // bir gizlemeyi eziyordu (tanıtım açıkken sekmeler VoiceOver'a görünüyordu).
            // `isEnabled: false` iken modifier hiçbir şey yazmıyor (iOS 18).
            .accessibilityHidden(true, isEnabled: isPresented)
            .overlay {
                ZStack {
                    if isPresented {
                        Color.bgScrim
                            .ignoresSafeArea()
                            .contentShape(.rect)
                            .onTapGesture { isPresented = false }
                            .accessibilityHidden(true)
                            .transition(.opacity)

                        DialogCard(onClose: { isPresented = false }, content: dialogContent)
                            .padding(DS.Space.xl)
                            .transition(.dialog)
                    }
                }
                // Değer nereden değişirse değişsin (router, deep link) geçiş oynasın;
                // çağıranın `withAnimation` yazmasına gerek yok.
                .animation(DS.Motion.smooth, value: isPresented)
            }
    }
}

private struct DialogCard<Content: View>: View {
    let onClose: () -> Void
    @ViewBuilder let content: () -> Content

    var body: some View {
        // Önce olduğu gibi dener; ekrana sığmazsa (AX boyutları) kayan alana düşer.
        // Tanıtım slaytlarındaki desen (`IntroSlide`).
        ViewThatFits(in: .vertical) {
            padded
            ScrollView { padded }
                .scrollBounceBehavior(.basedOnSize)
                .clipShape(.rect(cornerRadius: DS.Radius.xl))
        }
        .frame(maxWidth: Self.maxWidth)
        .background {
            // Gölge içeriğe değil zemine: yoksa metinlerin de gölgesi düşerdi.
            RoundedRectangle(cornerRadius: DS.Radius.xl)
                .fill(.bgGroupedSecondary)
                .elevation(.overlay)
        }
        .overlay(alignment: .topTrailing) { closeButton }
        .accessibilityElement(children: .contain)
        // VoiceOver kartın dışına çıkmıyor; iki parmakla "Z" kapatıyor.
        .accessibilityAddTraits(.isModal)
        .accessibilityAction(.escape, onClose)
        // Odak pencereye geçsin: VoiceOver'a "ekran değişti" duyurusu. Odak kartın ilk
        // öğesine (başlık) gidiyor.
        .onAppear { AccessibilityNotification.ScreenChanged().post() }
    }

    private var padded: some View {
        content()
            .padding(DS.Space.xl)
            .frame(maxWidth: .infinity)
    }

    private var closeButton: some View {
        Button(action: onClose) {
            Image(systemName: "xmark")
                .font(.system(size: Self.closeSymbolSize, weight: .bold))
                .foregroundStyle(.labelSecondary)
                .frame(width: Self.closeSide, height: Self.closeSide)
                .background(.fillSecondary, in: .circle)
                // Görünen daire 30 pt, dokunma alanı 44 pt.
                .frame(width: DS.Size.hitTarget, height: DS.Size.hitTarget)
        }
        .buttonStyle(.pressable)
        .keyboardShortcut(.cancelAction)
        .accessibilityLabel(Text("Kapat"))
        .padding(DS.Space.xs)
    }

    /// Geniş ekranda (yatay, iPad) kart uzayıp gitmesin.
    private static var maxWidth: CGFloat { 360 }
    private static var closeSide: CGFloat { 30 }
    private static var closeSymbolSize: CGFloat { 13 }
}

#Preview("Pencere") {
    @Previewable @State var isPresented = true

    Button("Pencereyi aç") { isPresented = true }
        .buttonStyle(.tinted)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(.bgGrouped)
        .modalDialog(isPresented: $isPresented) {
            VStack(spacing: DS.Space.md) {
                Pofi(size: 120, soot: 0.6)
                Text("Pofi iyileşiyor")
                    .font(.roundedTitle)
                    .foregroundStyle(.labelPrimary)
                Text("Kısa, tek konulu bir içerik. Çarpı, örtü ya da Esc kapatır.")
                    .foregroundStyle(.labelSecondary)
                    .multilineTextAlignment(.center)
            }
        }
}
