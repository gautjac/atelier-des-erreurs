import SwiftUI

struct TextModeView: View {
    @EnvironmentObject var store: AtelierStore

    var body: some View {
        HSplitView {
            // Left: input + controls + critique.
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    inputCard
                    controls
                    CritiqueBar(canRun: !store.textVariants.isEmpty)
                }
                .padding(16)
            }
            .frame(minWidth: 320, idealWidth: 400, maxWidth: 520)
            .background(Theme.base)

            // Right: original + mutation cards.
            ScrollView {
                VStack(alignment: .leading, spacing: 12) {
                    if !store.sourceText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty,
                       !store.textVariants.isEmpty {
                        OriginalCard(text: store.sourceText)
                    }
                    if store.textVariants.isEmpty {
                        emptyState
                    } else {
                        ForEach(store.textVariants) { v in
                            TextMutationCard(variant: v)
                        }
                    }
                }
                .padding(16)
            }
            .frame(minWidth: 420)
            .background(Theme.surface.opacity(0.5))
        }
    }

    private var inputCard: some View {
        VStack(alignment: .leading, spacing: 8) {
            CodeLabel(text: Loc.t("COLLE UN PARAGRAPHE", "PASTE A PARAGRAPH"),
                      color: Theme.inkFaint)
            TextEditor(text: $store.sourceText)
                .font(Theme.display(13))
                .scrollContentBackground(.hidden)
                .frame(minHeight: 180)
                .padding(8)
                .background(Theme.base, in: RoundedRectangle(cornerRadius: Theme.corner))
                .labBorder(Theme.hairlineStrong)
                .foregroundStyle(Theme.ink)
        }
        .padding(14)
        .background(Theme.surface, in: RoundedRectangle(cornerRadius: Theme.corner))
        .labBorder()
    }

    private var controls: some View {
        VStack(alignment: .leading, spacing: 10) {
            MutationButton(
                title: Loc.t("Brise ce texte (10 mutations)",
                             "Break this text (10 mutations)"),
                icon: "scissors",
                enabled: !store.sourceText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            ) { store.generateTextVariants() }

            HStack(spacing: 10) {
                MutationButton(
                    title: Loc.t("+ 4 mutations Claude", "+ 4 Claude mutations"),
                    icon: "sparkles",
                    filled: false,
                    enabled: store.hasKey
                        && !store.textVariants.isEmpty
                        && !store.isGeneratingAIText
                ) { store.generateAITextVariants() }
                if store.isGeneratingAIText {
                    ProgressView().controlSize(.small).tint(Theme.mutation)
                }
            }
            if !store.hasKey {
                CodeLabel(text: Loc.t("les mutations Claude nécessitent une clé (Réglages)",
                                      "Claude mutations need a key (Settings)"),
                          color: Theme.inkFaint)
            }
            if let err = store.aiTextError {
                CodeLabel(text: err, color: Theme.mutation)
            }
        }
    }

    private var emptyState: some View {
        VStack(spacing: 12) {
            MutationGlyph().frame(width: 40, height: 52)
            Text(Loc.t("Colle ton texte, puis brise-le.",
                       "Paste your text, then break it."))
                .font(Theme.display(15, weight: .medium))
                .foregroundStyle(Theme.inkDim)
            Text(Loc.t("Dix coupes locales, instantanées. Aucune clé requise.",
                       "Ten local cuts, instant. No key required."))
                .font(Theme.display(11))
                .foregroundStyle(Theme.inkFaint)
        }
        .frame(maxWidth: .infinity, minHeight: 240)
    }
}

// MARK: - Cards

private struct OriginalCard: View {
    let text: String
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            CodeLabel(text: Loc.t("ORIGINAL · TROP PRUDENT", "ORIGINAL · TOO SAFE"),
                      color: Theme.inkFaint)
            Text(text)
                .font(Theme.display(13))
                .foregroundStyle(Theme.inkDim)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Theme.surface, in: RoundedRectangle(cornerRadius: Theme.corner))
        .labBorder()
    }
}

private struct TextMutationCard: View {
    @EnvironmentObject var store: AtelierStore
    let variant: TextVariant
    @State private var copied = false

    private var starred: Bool { store.starredText.contains(variant.id) }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 8) {
                CodeLabel(text: variant.code,
                          color: variant.isAI ? Theme.approval : Theme.mutation)
                if variant.isAI {
                    Text("CLAUDE")
                        .font(Theme.mono(8, weight: .bold))
                        .foregroundStyle(Theme.approval)
                        .padding(.horizontal, 5).padding(.vertical, 2)
                        .background(Theme.approval.opacity(0.12),
                                    in: RoundedRectangle(cornerRadius: 2))
                }
                Spacer()
                StarButton(isStarred: starred) { store.toggleStarText(variant) }
            }
            Text(variant.text)
                .font(Theme.display(14))
                .foregroundStyle(Theme.ink)
                .fixedSize(horizontal: false, vertical: true)
                .textSelection(.enabled)
            HStack(spacing: 10) {
                Text(variant.rationale)
                    .font(Theme.display(10))
                    .foregroundStyle(Theme.inkFaint)
                    .italic()
                    .fixedSize(horizontal: false, vertical: true)
                Spacer()
                Button {
                    store.copyText(variant)
                    copied = true
                    DispatchQueue.main.asyncAfter(deadline: .now() + 1.2) { copied = false }
                } label: {
                    CodeLabel(text: copied ? Loc.t("COPIÉ ✓", "COPIED ✓")
                                           : Loc.t("COPIER", "COPY"),
                              color: copied ? Theme.approval : Theme.ink)
                }.buttonStyle(.plain)
            }
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Theme.surfaceRaised, in: RoundedRectangle(cornerRadius: Theme.corner))
        .overlay(
            RoundedRectangle(cornerRadius: Theme.corner)
                .strokeBorder(starred ? Theme.approval.opacity(0.6)
                                      : (variant.isAI ? Theme.approval.opacity(0.25) : Theme.hairline),
                              lineWidth: 1)
        )
    }
}
