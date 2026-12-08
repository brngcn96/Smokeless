//
//  BreathingStep.swift
//  Smokeless
//

import SwiftUI

/// "İstek geldi"nin isteğe bağlı ilk adımı: Pofi ile üç nefes, sonra form.
///
/// Fazları bu view yürütüyor (`.task` içinde bir döngü) ve hem yazıya hem Pofi'ye
/// aynı `phase` değerini veriyor; ikisi hiç kaymadan birlikte ilerliyor. Reduce
/// Motion'da Pofi durağan, yalnızca yazı sayıyor.
struct BreathingStep: View {
    /// Üç nefes bitince ya da "Atla"ya basılınca.
    let onFinish: () -> Void

    @State private var phase: BreathPhase = .rest
    @State private var cycle = 1

    var body: some View {
        VStack(spacing: DS.Space.xl) {
            Spacer(minLength: 0)

            Pofi(mood: .calm, size: 160, phase: phase)

            VStack(spacing: DS.Space.xs) {
                Text(phase.instruction)
                    .font(.roundedTitle)
                    .foregroundStyle(.labelPrimary)
                    // Yazı değişince eskisi solup yenisi geliyor; zıplamıyor.
                    .contentTransition(.opacity)
                    .animation(DS.Motion.smooth, value: phase.instruction.key)
                Text("Nefes \(cycle) / \(BreathingSession.cycles)")
                    .font(.subheadline)
                    .monospacedDigit()
                    .foregroundStyle(.labelSecondary)
            }
            // VoiceOver her fazı okusun: değişen tek öğe.
            .accessibilityElement(children: .combine)
            .accessibilityAddTraits(.updatesFrequently)

            Spacer(minLength: 0)

            VStack(spacing: DS.Space.sm) {
                Text("İstek dalga gibidir; birkaç dakikada geçer.")
                    .font(.footnote)
                    .foregroundStyle(.labelSecondary)
                    .multilineTextAlignment(.center)
                Button("Atla", action: onFinish)
                    .buttonStyle(.gray)
                    .controlSize(.large)
            }
        }
        .padding(DS.Layout.screenMargin)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        // View kaybolursa (Atla, Vazgeç) döngü kendiliğinden iptal oluyor.
        .task { await breathe() }
    }

    private func breathe() async {
        for step in BreathingSession.steps {
            cycle = step.cycle
            phase = step.phase
            do {
                try await Task.sleep(for: .seconds(step.phase.duration))
            } catch {
                return // iptal: kullanıcı atladı ya da sheet kapandı
            }
        }
        onFinish()
    }
}

#Preview("Benimle nefes al") {
    BreathingStep {}
        .background(.bgGrouped)
}
