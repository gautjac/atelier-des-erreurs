import SwiftUI

/// Light onboarding explaining the philosophy of the studio.
struct OnboardingView: View {
    @EnvironmentObject var store: AtelierStore

    private struct Beat: Identifiable {
        let id = UUID()
        let code: String
        let title: String
        let body: String
    }

    private var beats: [Beat] {
        [
            Beat(code: "01 · LE POSTULAT",
                 title: Loc.t("Ta première idée était trop prudente.",
                              "Your first idea was too safe."),
                 body: Loc.t("Le travail fini est souvent le brouillon le plus sage. L'atelier prend ce que tu crois terminé et le casse — pour voir ce qui survit.",
                             "Finished work is often the safest draft. The studio takes what you think is done and breaks it — to see what survives.")),
            Beat(code: "02 · DIX ERREURS",
                 title: Loc.t("Je brise ton image ou ton texte dix façons.",
                              "I break your image or text ten ways."),
                 body: Loc.t("Cadrage hors-centre, mauvaise teinte, coupe de la première phrase… des erreurs qu'un artiste audacieux oserait. Tout est local, déterministe, hors-ligne.",
                             "Off-center crop, wrong hue, cut the first line… mistakes a bold artist would dare. All local, deterministic, offline.")),
            Beat(code: "03 · TON CHOIX",
                 title: Loc.t("Tu choisis l'erreur secrètement meilleure.",
                              "You pick the mistake that's secretly better."),
                 body: Loc.t("Compare en plein écran, garde tes favoris, exporte ou copie. Avec une clé Anthropic (optionnelle), Claude propose des mutations plus riches et argumente que tu jouais trop sûr.",
                             "Compare full-screen, star favorites, export or copy. With an optional Anthropic key, Claude adds richer mutations and argues you were playing it too safe.")),
        ]
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: 12) {
                MutationGlyph().frame(width: 22, height: 30)
                Text("ATELIER DES ERREURS")
                    .font(Theme.mono(13, weight: .bold))
                    .tracking(1.5)
                    .foregroundStyle(Theme.ink)
            }
            .padding(.bottom, 22)

            VStack(alignment: .leading, spacing: 18) {
                ForEach(beats) { beat in
                    VStack(alignment: .leading, spacing: 5) {
                        CodeLabel(text: beat.code, color: Theme.mutation)
                        Text(beat.title)
                            .font(Theme.display(16, weight: .semibold))
                            .foregroundStyle(Theme.ink)
                        Text(beat.body)
                            .font(Theme.display(12))
                            .foregroundStyle(Theme.inkDim)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
            }

            Spacer()

            HStack {
                Spacer()
                MutationButton(title: Loc.t("Entrer dans l'atelier", "Enter the studio"),
                               icon: "arrow.right") {
                    store.dismissOnboarding()
                }
            }
            .padding(.top, 20)
        }
        .padding(28)
        .frame(width: 560, height: 540)
        .background(Theme.base)
    }
}
