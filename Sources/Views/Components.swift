import SwiftUI

/// A primary "mutation" action button — magenta fill, mono label.
struct MutationButton: View {
    let title: String
    var icon: String? = nil
    var filled: Bool = true
    var enabled: Bool = true
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 7) {
                if let icon { Image(systemName: icon).font(.system(size: 11, weight: .bold)) }
                Text(title.uppercased())
                    .font(Theme.mono(10, weight: .semibold))
                    .tracking(1)
            }
            .foregroundStyle(filled ? Theme.base : Theme.mutation)
            .padding(.horizontal, 14)
            .padding(.vertical, 8)
            .background(filled ? Theme.mutation : Color.clear,
                        in: RoundedRectangle(cornerRadius: Theme.corner))
            .overlay(
                RoundedRectangle(cornerRadius: Theme.corner)
                    .strokeBorder(Theme.mutation, lineWidth: filled ? 0 : 1)
            )
            .opacity(enabled ? 1 : 0.35)
        }
        .buttonStyle(.plain)
        .disabled(!enabled)
    }
}

/// A small mono caption with the studio's tracking.
struct CodeLabel: View {
    let text: String
    var color: Color = Theme.inkDim
    var body: some View {
        Text(text)
            .font(Theme.mono(9, weight: .medium))
            .tracking(0.5)
            .foregroundStyle(color)
            .lineLimit(1)
            .truncationMode(.middle)
    }
}

/// A star toggle in the studio's accent.
struct StarButton: View {
    let isStarred: Bool
    let action: () -> Void
    var body: some View {
        Button(action: action) {
            Image(systemName: isStarred ? "star.fill" : "star")
                .font(.system(size: 12, weight: .semibold))
                .foregroundStyle(isStarred ? Theme.approval : Theme.inkFaint)
        }
        .buttonStyle(.plain)
        .help(Loc.t("Garder en favori", "Star this one"))
    }
}

/// The "La critique" panel — shown when a Claude critique is available.
struct CritiquePanel: View {
    let critique: AIFeatures.Critique
    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 8) {
                Image(systemName: "quote.opening")
                    .font(.system(size: 11, weight: .bold))
                    .foregroundStyle(Theme.mutation)
                Text(Loc.t("LA CRITIQUE", "THE CRITIQUE"))
                    .font(Theme.mono(10, weight: .bold))
                    .tracking(1.5)
                    .foregroundStyle(Theme.mutation)
            }
            Text(critique.argument)
                .font(Theme.display(14, weight: .medium))
                .foregroundStyle(Theme.ink)
                .fixedSize(horizontal: false, vertical: true)
            HStack(spacing: 8) {
                Text(Loc.t("MON CHOIX", "MY PICK"))
                    .font(Theme.mono(9, weight: .semibold))
                    .foregroundStyle(Theme.inkFaint)
                Text(critique.pickCode)
                    .font(Theme.mono(10, weight: .bold))
                    .foregroundStyle(Theme.approval)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 3)
                    .background(Theme.approval.opacity(0.12),
                                in: RoundedRectangle(cornerRadius: 3))
            }
            Text(critique.why)
                .font(Theme.display(12))
                .foregroundStyle(Theme.inkDim)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Theme.surfaceRaised, in: RoundedRectangle(cornerRadius: Theme.corner))
        .overlay(
            RoundedRectangle(cornerRadius: Theme.corner)
                .strokeBorder(Theme.mutation.opacity(0.4), lineWidth: 1)
        )
    }
}

/// A reusable "argue my instinct was too safe" action row that triggers the
/// optional critique, with inline loading / error / disabled-no-key states.
struct CritiqueBar: View {
    @EnvironmentObject var store: AtelierStore
    let canRun: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 12) {
                MutationButton(
                    title: Loc.t("Argumente que j'étais trop prudent",
                                 "Argue I was too safe"),
                    icon: "flame.fill",
                    filled: false,
                    enabled: store.hasKey && canRun && !store.isCritiquing
                ) { store.runCritique() }

                if store.isCritiquing {
                    ProgressView().controlSize(.small).tint(Theme.mutation)
                }
                if !store.hasKey {
                    CodeLabel(text: Loc.t("nécessite une clé Anthropic (Réglages)",
                                          "needs an Anthropic key (Settings)"),
                              color: Theme.inkFaint)
                }
                Spacer()
            }
            if let err = store.critiqueError {
                CodeLabel(text: err, color: Theme.mutation)
            }
            if let c = store.critique {
                CritiquePanel(critique: c)
            }
        }
    }
}
