import SwiftUI

struct SettingsView: View {
    @EnvironmentObject var store: AtelierStore
    @Environment(\.dismiss) private var dismiss

    @State private var keyInput: String = ""
    @State private var saved = false

    var body: some View {
        VStack(alignment: .leading, spacing: 18) {
            HStack {
                Text(Loc.t("RÉGLAGES", "SETTINGS"))
                    .font(Theme.mono(13, weight: .bold))
                    .tracking(1.5)
                    .foregroundStyle(Theme.ink)
                Spacer()
                Button { dismiss() } label: {
                    Image(systemName: "xmark")
                        .font(.system(size: 12, weight: .bold))
                        .foregroundStyle(Theme.inkDim)
                }.buttonStyle(.plain)
            }

            VStack(alignment: .leading, spacing: 10) {
                Text(Loc.t("Clé Anthropic (optionnelle)",
                           "Anthropic key (optional)"))
                    .font(Theme.display(15, weight: .semibold))
                    .foregroundStyle(Theme.ink)
                Text(Loc.t("L'atelier fonctionne entièrement sans clé : toutes les erreurs d'image et les mutations de texte locales sont gratuites et hors-ligne. Une clé débloque uniquement les mutations Claude plus riches et « La critique ». La clé est stockée dans le Trousseau, jamais en clair, jamais transmise ailleurs qu'à l'API d'Anthropic.",
                           "The studio works fully without a key: every image mistake and local text mutation is free and offline. A key only unlocks the richer Claude mutations and \"La critique\". The key is stored in the Keychain, never in plaintext, never sent anywhere but Anthropic's API."))
                    .font(Theme.display(12))
                    .foregroundStyle(Theme.inkDim)
                    .fixedSize(horizontal: false, vertical: true)
            }

            HStack(spacing: 8) {
                Circle()
                    .fill(store.hasKey ? Theme.approval : Theme.inkFaint)
                    .frame(width: 8, height: 8)
                Text(store.hasKey
                     ? Loc.t("Une clé est enregistrée.", "A key is saved.")
                     : Loc.t("Aucune clé enregistrée.", "No key saved."))
                    .font(Theme.mono(10))
                    .foregroundStyle(Theme.inkDim)
            }

            SecureField(Loc.t("sk-ant-…", "sk-ant-…"), text: $keyInput)
                .textFieldStyle(.plain)
                .font(Theme.mono(12))
                .foregroundStyle(Theme.ink)
                .padding(10)
                .background(Theme.base, in: RoundedRectangle(cornerRadius: Theme.corner))
                .labBorder(Theme.hairlineStrong)

            HStack(spacing: 12) {
                MutationButton(title: Loc.t("Enregistrer la clé", "Save key"),
                               icon: "key.fill",
                               enabled: !keyInput.trimmingCharacters(in: .whitespaces).isEmpty) {
                    Keychain.save(keyInput.trimmingCharacters(in: .whitespacesAndNewlines))
                    keyInput = ""
                    store.refreshKeyState()
                    saved = true
                    DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) { saved = false }
                }
                if store.hasKey {
                    Button {
                        Keychain.delete()
                        store.refreshKeyState()
                    } label: {
                        CodeLabel(text: Loc.t("SUPPRIMER", "REMOVE"), color: Theme.mutation)
                    }.buttonStyle(.plain)
                }
                if saved {
                    CodeLabel(text: Loc.t("enregistrée ✓", "saved ✓"), color: Theme.approval)
                }
                Spacer()
            }

            Spacer()

            Text(Loc.t("Modèle : claude-opus-4-8 · v1.0",
                       "Model: claude-opus-4-8 · v1.0"))
                .font(Theme.mono(9))
                .foregroundStyle(Theme.inkFaint)
        }
        .padding(24)
        .frame(width: 480, height: 440)
        .background(Theme.surface)
    }
}
