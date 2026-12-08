//
//  CravingResultView.swift
//  Smokeless
//

import SwiftUI

/// Kayıttan sonraki son adım. "Direndim" → Pofi kutluyor, "+1 direnç", başarı
/// haptic'i. "İçtim" → Pofi elleri kalbinde, yargılamayan bir cümle, haptic yok.
struct CravingResultView: View {
    let outcome: CravingOutcome
    let onDone: () -> Void

    @State private var appeared = false

    var body: some View {
        VStack(spacing: DS.Space.xl) {
            Spacer(minLength: 0)

            Pofi(mood: outcome.mood, size: 160)
                .modifier(MotionEffect.pop(!appeared))

            VStack(spacing: DS.Space.xs) {
                Text(outcome.title)
                    .font(.roundedTitle)
                    .foregroundStyle(outcome.resisted ? .accentOnSubtle : .labelPrimary)
                Text(outcome.message)
                    .font(.body)
                    .foregroundStyle(.labelSecondary)
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .accessibilityElement(children: .combine)
            .modifier(MotionEffect.rise(!appeared))

            Spacer(minLength: 0)

            Button("Tamam", action: onDone)
                .buttonStyle(.filled)
                .controlSize(.large)
        }
        .padding(DS.Layout.screenMargin)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        // Haptic yalnızca "Direndim"de (`cravingSaved` "İçtim"de `nil` döndürüyor).
        .sensoryFeedback(trigger: appeared) { _, isVisible in
            isVisible ? .cravingSaved(resisted: outcome.resisted) : nil
        }
        .onAppear {
            withAnimation(DS.Motion.bouncy) { appeared = true }
        }
    }
}

#Preview("Direndim") {
    CravingResultView(outcome: CravingOutcome(resisted: true)) {}
        .background(.bgGrouped)
}

#Preview("İçtim") {
    CravingResultView(outcome: CravingOutcome(resisted: false)) {}
        .background(.bgGrouped)
}
