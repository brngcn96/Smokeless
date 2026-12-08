//
//  CelebrationCard.swift
//  Smokeless
//

import SwiftUI

/// Yeni bir kilometre taşına ulaşınca Bugün'ün en üstünde **bir kez** görünen kart.
/// Figma: Components › Celebration Card. Pofi / Celebrate, konfeti, somut kazanç.
///
/// Kartın kendisi kuralı bilmiyor: hangi taşın kutlanacağına `MilestoneCelebration`
/// karar veriyor, "Devam et" ise kaydı yazan closure'ı çağırıyor.
struct CelebrationCard: View {
    let milestone: HealthMilestone
    let cigarettesAvoided: Int
    let moneySaved: Double
    let onContinue: () -> Void

    @State private var burst = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        VStack(spacing: DS.Space.twoXS + 2) {
            Pofi(mood: .celebrate, size: 128)
                .accessibilityHidden(true)

            Text("Kilometre taşı")
                .textCase(.uppercase)
                .font(.roundedCaption)
                .foregroundStyle(.featureMilestoneOnSubtle)

            Text("\(Text(milestone.title)) dumansız!")
                .font(.roundedTitle)
                .foregroundStyle(.labelPrimary)
                .multilineTextAlignment(.center)
                .accessibilityAddTraits(.isHeader)

            message
                .font(.subheadline)
                .foregroundStyle(.labelSecondary)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)

            VStack(spacing: DS.Space.twoXS) {
                Button(action: onContinue) {
                    Text("Devam et").frame(maxWidth: .infinity)
                }
                .buttonStyle(.filled)
                .controlSize(.large)

                // Paylaşım sistem sayfasıyla: hangi uygulamaya gideceğini kullanıcı seçiyor,
                // biz yalnızca metni veriyoruz. UIKit'teki `UIActivityViewController`.
                ShareLink(item: shareText) {
                    Text("Paylaş")
                        .font(.body.weight(.semibold))
                        .frame(maxWidth: .infinity, minHeight: DS.Size.hitTarget)
                }
                .tint(.accentDefault)
            }
            .padding(.top, 14)
        }
        .padding(DS.Space.xl)
        .padding(.top, -DS.Space.twoXS)
        .frame(maxWidth: .infinity)
        // Konfeti kartın arkasında, yazının altında kalıyor; kartın köşelerinden taşmasın
        // diye aşağıdaki `clipShape` hepsini birlikte kırpıyor.
        .background { Confetti(isBursting: burst) }
        .background(.featureMilestoneSubtle)
        .clipShape(.rect(cornerRadius: DS.Radius.xl))
        .elevation(.card)
        // Kart açılınca bir kez `.success` (Figma › Haptics: "Kilometre taşı kutlaması").
        .sensoryFeedback(.milestone, trigger: burst) { _, new in new }
        .task { await startBurst() }
        .accessibilityElement(children: .contain)
    }

    /// Taşın bedendeki karşılığı; kazanç varsa somut sayılar. 20 dakikada henüz
    /// içilmeyen sigara 0 — "0 sigara içmedin" demek yerine yalnızca bedeni anlatıyoruz.
    private var message: Text {
        guard cigarettesAvoided > 0 else { return Text(milestone.detail) }
        let money = moneySaved.formatted(.currency(code: Self.currencyCode).precision(.fractionLength(0)))
        return Text("\(Text(milestone.detail)). Şimdiye kadar \(cigarettesAvoided) sigara içmedin ve \(money) biriktirdin.")
    }

    private var shareText: String {
        String(localized: "\(String(localized: milestone.title)) dumansızım! Smokeless ile sigarayı bırakıyorum.")
    }

    private static var currencyCode: String { Locale.current.currency?.identifier ?? "TRY" }

    /// Kısa bekleme: kart önce yerine otursun, konfeti ondan sonra patlasın.
    private func startBurst() async {
        guard !burst else { return }
        if !reduceMotion { try? await Task.sleep(for: .milliseconds(250)) }
        burst = true
    }
}

#Preview {
    LightDarkPreview {
        CelebrationCard(
            milestone: HealthMilestone.all[4],
            cigarettesAvoided: 60,
            moneySaved: 225,
            onContinue: {}
        )
        .padding()
    }
}
