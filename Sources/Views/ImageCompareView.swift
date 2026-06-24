import SwiftUI

/// Full-size before/after comparison for a chosen mistake. A draggable wipe
/// reveals the variant over the original.
struct ImageCompareView: View {
    @EnvironmentObject var store: AtelierStore
    @Environment(\.dismiss) private var dismiss
    let variant: ImageVariant

    @State private var split: CGFloat = 0.5

    private var starred: Bool { store.starredImage.contains(variant.id) }

    var body: some View {
        VStack(spacing: 0) {
            header
            Divider().overlay(Theme.hairline)
            GeometryReader { geo in
                ZStack {
                    Theme.base
                    if let src = store.sourceImage {
                        // Original underneath.
                        Image(nsImage: src)
                            .resizable().scaledToFit()
                            .frame(width: geo.size.width, height: geo.size.height)
                        // Variant on top, clipped to the wipe.
                        Image(nsImage: variant.image)
                            .resizable().scaledToFit()
                            .frame(width: geo.size.width, height: geo.size.height)
                            .mask(alignment: .leading) {
                                Rectangle().frame(width: geo.size.width * split)
                            }
                        // Wipe handle.
                        wipeHandle(in: geo)
                        // Labels.
                        VStack {
                            HStack {
                                tag(Loc.t("ORIGINAL", "ORIGINAL"), Theme.inkDim)
                                Spacer()
                                tag(variant.mistake.code, Theme.mutation)
                            }
                            Spacer()
                        }
                        .padding(14)
                    }
                }
                .contentShape(Rectangle())
                .gesture(
                    DragGesture(minimumDistance: 0)
                        .onChanged { value in
                            split = min(1, max(0, value.location.x / geo.size.width))
                        }
                )
            }
            Divider().overlay(Theme.hairline)
            footer
        }
        .frame(width: 820, height: 640)
        .background(Theme.base)
    }

    private var header: some View {
        HStack {
            VStack(alignment: .leading, spacing: 2) {
                CodeLabel(text: variant.mistake.code, color: Theme.mutation)
                Text(variant.mistake.rationale)
                    .font(Theme.display(13))
                    .foregroundStyle(Theme.ink)
            }
            Spacer()
            StarButton(isStarred: starred) { store.toggleStarImage(variant) }
            Button { dismiss() } label: {
                Image(systemName: "xmark")
                    .font(.system(size: 12, weight: .bold))
                    .foregroundStyle(Theme.inkDim)
            }.buttonStyle(.plain)
        }
        .padding(16)
        .background(Theme.surface)
    }

    private var footer: some View {
        HStack(spacing: 14) {
            CodeLabel(text: Loc.t("glisse pour comparer", "drag to compare"),
                      color: Theme.inkFaint)
            Spacer()
            MutationButton(title: Loc.t("Exporter ce PNG", "Export this PNG"),
                           icon: "square.and.arrow.down") {
                store.exportImageVariant(variant)
            }
        }
        .padding(16)
        .background(Theme.surface)
    }

    private func wipeHandle(in geo: GeometryProxy) -> some View {
        Rectangle()
            .fill(Theme.approval)
            .frame(width: 2)
            .overlay(
                Circle()
                    .fill(Theme.approval)
                    .frame(width: 18, height: 18)
                    .overlay(
                        Image(systemName: "arrow.left.and.right")
                            .font(.system(size: 8, weight: .bold))
                            .foregroundStyle(Theme.base)
                    )
            )
            .position(x: geo.size.width * split, y: geo.size.height / 2)
    }

    private func tag(_ text: String, _ color: Color) -> some View {
        Text(text)
            .font(Theme.mono(9, weight: .bold))
            .foregroundStyle(color)
            .padding(.horizontal, 8).padding(.vertical, 4)
            .background(.black.opacity(0.45), in: RoundedRectangle(cornerRadius: 3))
    }
}
