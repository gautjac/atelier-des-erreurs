import SwiftUI
import UniformTypeIdentifiers

struct ImageModeView: View {
    @EnvironmentObject var store: AtelierStore

    var body: some View {
        Group {
            if store.sourceImage == nil {
                ImageDropZone()
            } else {
                ImageStudio()
            }
        }
    }
}

// MARK: - Drop zone

private struct ImageDropZone: View {
    @EnvironmentObject var store: AtelierStore
    @State private var isTargeted = false

    var body: some View {
        VStack(spacing: 20) {
            MutationGlyph().frame(width: 48, height: 64)
            VStack(spacing: 6) {
                Text(Loc.t("Donne-moi une image finie.",
                           "Give me a finished image."))
                    .font(Theme.display(22, weight: .semibold))
                    .foregroundStyle(Theme.ink)
                Text(Loc.t("Je vais la briser dix façons. Tu choisis l'erreur secrètement meilleure.",
                           "I'll break it ten ways. You pick the mistake that's secretly better."))
                    .font(Theme.display(13))
                    .foregroundStyle(Theme.inkDim)
            }
            MutationButton(title: Loc.t("Ouvrir une image", "Open an image"),
                           icon: "photo") { openPanel() }
            CodeLabel(text: Loc.t("ou glisse-dépose · PNG · JPEG · HEIC · TIFF",
                                  "or drag & drop · PNG · JPEG · HEIC · TIFF"),
                      color: Theme.inkFaint)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .padding(40)
        .background(isTargeted ? Theme.mutation.opacity(0.06) : Color.clear)
        .overlay(
            RoundedRectangle(cornerRadius: 10)
                .strokeBorder(style: StrokeStyle(lineWidth: 1.5, dash: [6, 5]))
                .foregroundStyle(isTargeted ? Theme.mutation : Theme.hairlineStrong)
                .padding(24)
        )
        .onDrop(of: [.fileURL, .image], isTargeted: $isTargeted) { providers in
            handleDrop(providers)
        }
    }

    private func openPanel() {
        let panel = NSOpenPanel()
        panel.allowedContentTypes = [.png, .jpeg, .heic, .tiff, .image]
        panel.allowsMultipleSelection = false
        if panel.runModal() == .OK, let url = panel.url {
            store.loadImage(from: url)
        }
    }

    private func handleDrop(_ providers: [NSItemProvider]) -> Bool {
        guard let provider = providers.first else { return false }
        if provider.canLoadObject(ofClass: NSImage.self) {
            _ = provider.loadObject(ofClass: NSImage.self) { obj, _ in
                if let img = obj as? NSImage {
                    Task { @MainActor in store.load(image: img) }
                }
            }
            return true
        }
        _ = provider.loadObject(ofClass: URL.self) { url, _ in
            if let url, let img = NSImage(contentsOf: url) {
                Task { @MainActor in
                    store.sourceFilename = url.lastPathComponent
                    store.load(image: img)
                }
            }
        }
        return true
    }
}

// MARK: - Studio (source + grid + compare)

private struct ImageStudio: View {
    @EnvironmentObject var store: AtelierStore

    private let columns = [GridItem(.adaptive(minimum: 168, maximum: 220), spacing: 12)]

    var body: some View {
        HSplitView {
            // Left: source + controls + critique.
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    sourceCard
                    CritiqueBar(canRun: !store.imageVariants.isEmpty)
                }
                .padding(16)
            }
            .frame(minWidth: 300, idealWidth: 360, maxWidth: 460)
            .background(Theme.base)

            // Right: the gallery of mistakes.
            ScrollView {
                if store.isGeneratingImages {
                    HStack(spacing: 10) {
                        ProgressView().controlSize(.small).tint(Theme.mutation)
                        CodeLabel(text: Loc.t("génération des erreurs…", "generating mistakes…"))
                    }
                    .frame(maxWidth: .infinity, minHeight: 200)
                } else {
                    LazyVGrid(columns: columns, spacing: 12) {
                        ForEach(store.imageVariants) { v in
                            ImageTile(variant: v)
                        }
                    }
                    .padding(16)
                }
            }
            .frame(minWidth: 420)
            .background(Theme.surface.opacity(0.5))
        }
        .sheet(item: $store.selectedImageVariant) { v in
            ImageCompareView(variant: v)
        }
    }

    private var sourceCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                CodeLabel(text: "SOURCE", color: Theme.inkFaint)
                Spacer()
                Button {
                    store.sourceImage = nil
                    store.imageVariants = []
                } label: {
                    CodeLabel(text: Loc.t("CHANGER", "REPLACE"), color: Theme.mutation)
                }
                .buttonStyle(.plain)
            }
            if let img = store.sourceImage {
                Image(nsImage: img)
                    .resizable()
                    .scaledToFit()
                    .frame(maxHeight: 260)
                    .clipShape(RoundedRectangle(cornerRadius: Theme.corner))
                    .labBorder(Theme.hairlineStrong)
            }
            Text(store.sourceFilename)
                .font(Theme.mono(10))
                .foregroundStyle(Theme.inkDim)
                .lineLimit(1)
                .truncationMode(.middle)
        }
        .padding(14)
        .background(Theme.surface, in: RoundedRectangle(cornerRadius: Theme.corner))
        .labBorder()
    }
}

// MARK: - Tile

private struct ImageTile: View {
    @EnvironmentObject var store: AtelierStore
    let variant: ImageVariant
    @State private var hovering = false

    private var starred: Bool { store.starredImage.contains(variant.id) }

    var body: some View {
        VStack(spacing: 0) {
            ZStack(alignment: .topTrailing) {
                Image(nsImage: variant.image)
                    .resizable()
                    .scaledToFill()
                    .frame(height: 130)
                    .clipped()
                StarButton(isStarred: starred) { store.toggleStarImage(variant) }
                    .padding(6)
                    .background(.black.opacity(0.35), in: Circle())
                    .padding(6)
                if hovering {
                    Color.black.opacity(0.35)
                    VStack {
                        Spacer()
                        Text(Loc.t("COMPARER", "COMPARE"))
                            .font(Theme.mono(10, weight: .bold))
                            .foregroundStyle(Theme.approval)
                        Spacer()
                    }
                    .frame(maxWidth: .infinity)
                }
            }
            .frame(height: 130)
            .clipShape(RoundedRectangle(cornerRadius: Theme.tileCorner))

            VStack(alignment: .leading, spacing: 4) {
                CodeLabel(text: variant.mistake.code, color: Theme.mutation)
                Text(variant.mistake.rationale)
                    .font(Theme.display(10))
                    .foregroundStyle(Theme.inkDim)
                    .lineLimit(2)
                    .fixedSize(horizontal: false, vertical: true)
                HStack(spacing: 8) {
                    Button { store.selectedImageVariant = variant } label: {
                        CodeLabel(text: Loc.t("VOIR", "VIEW"), color: Theme.ink)
                    }.buttonStyle(.plain)
                    Button { store.exportImageVariant(variant) } label: {
                        CodeLabel(text: Loc.t("EXPORTER", "EXPORT"), color: Theme.approval)
                    }.buttonStyle(.plain)
                }
                .padding(.top, 2)
            }
            .padding(8)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .background(Theme.surfaceRaised, in: RoundedRectangle(cornerRadius: Theme.tileCorner))
        .overlay(
            RoundedRectangle(cornerRadius: Theme.tileCorner)
                .strokeBorder(starred ? Theme.approval.opacity(0.6) : Theme.hairline, lineWidth: 1)
        )
        .onHover { hovering = $0 }
        .onTapGesture { store.selectedImageVariant = variant }
    }
}
