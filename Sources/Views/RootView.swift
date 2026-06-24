import SwiftUI

struct RootView: View {
    @EnvironmentObject var store: AtelierStore

    var body: some View {
        ZStack {
            Theme.base.ignoresSafeArea()

            VStack(spacing: 0) {
                HeaderBar()
                Divider().overlay(Theme.hairline)
                Group {
                    switch store.mode {
                    case .image: ImageModeView()
                    case .text:  TextModeView()
                    }
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
        }
        .sheet(isPresented: $store.showOnboarding) {
            OnboardingView()
        }
        .sheet(isPresented: $store.showSettings) {
            SettingsView()
        }
    }
}

private struct HeaderBar: View {
    @EnvironmentObject var store: AtelierStore

    var body: some View {
        HStack(spacing: 16) {
            // Wordmark with the broken-bar mutation glyph.
            HStack(spacing: 10) {
                MutationGlyph()
                    .frame(width: 20, height: 26)
                VStack(alignment: .leading, spacing: 1) {
                    Text("ATELIER DES ERREURS")
                        .font(Theme.mono(12, weight: .semibold))
                        .tracking(1.5)
                        .foregroundStyle(Theme.ink)
                    Text(Loc.t("ta première idée était trop prudente",
                               "your first idea was too safe"))
                        .font(Theme.mono(9))
                        .foregroundStyle(Theme.inkFaint)
                }
            }

            Spacer()

            // Mode switch.
            ModeSwitch(mode: $store.mode)

            // Settings / key indicator.
            Button {
                store.showSettings = true
            } label: {
                HStack(spacing: 6) {
                    Circle()
                        .fill(store.hasKey ? Theme.approval : Theme.inkFaint)
                        .frame(width: 7, height: 7)
                    Text(store.hasKey ? "CLÉ·ACTIVE" : "SANS·CLÉ")
                        .font(Theme.mono(9, weight: .medium))
                        .foregroundStyle(Theme.inkDim)
                }
                .padding(.horizontal, 10)
                .padding(.vertical, 6)
                .background(Theme.surface, in: RoundedRectangle(cornerRadius: Theme.corner))
                .labBorder()
            }
            .buttonStyle(.plain)
            .help(Loc.t("Réglages — clé Anthropic optionnelle",
                        "Settings — optional Anthropic key"))
        }
        .padding(.horizontal, 18)
        .padding(.vertical, 12)
        .background(Theme.surface)
    }
}

struct ModeSwitch: View {
    @Binding var mode: WorkMode
    var body: some View {
        HStack(spacing: 0) {
            ForEach(WorkMode.allCases) { m in
                Button {
                    withAnimation(.easeInOut(duration: 0.15)) { mode = m }
                } label: {
                    Text(m.label.uppercased())
                        .font(Theme.mono(10, weight: .semibold))
                        .tracking(1)
                        .foregroundStyle(mode == m ? Theme.base : Theme.inkDim)
                        .padding(.horizontal, 16)
                        .padding(.vertical, 7)
                        .background(mode == m ? Theme.mutation : Color.clear)
                }
                .buttonStyle(.plain)
            }
        }
        .background(Theme.surfaceRaised)
        .clipShape(RoundedRectangle(cornerRadius: Theme.corner))
        .labBorder()
    }
}

/// The signature broken-bar glyph: a vertical stroke split in two, the lower
/// half offset — the productive error made into a logo.
struct MutationGlyph: View {
    var body: some View {
        GeometryReader { geo in
            let w = geo.size.width
            let h = geo.size.height
            let bar = w * 0.42
            Path { p in
                p.addRect(CGRect(x: 0, y: 0, width: bar, height: h * 0.52))
            }
            .fill(Theme.mutation)
            Path { p in
                p.addRect(CGRect(x: w - bar, y: h * 0.48, width: bar, height: h * 0.52))
            }
            .fill(Theme.mutation)
            // tiny chartreuse approval tick
            Path { p in
                p.move(to: CGPoint(x: w * 0.62, y: h * 0.86))
                p.addLine(to: CGPoint(x: w * 0.78, y: h * 0.96))
                p.addLine(to: CGPoint(x: w, y: h * 0.66))
            }
            .stroke(Theme.approval, lineWidth: 1.5)
        }
    }
}
