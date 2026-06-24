import SwiftUI
import AppKit
import UniformTypeIdentifiers

enum WorkMode: String, CaseIterable, Identifiable {
    case image, text
    var id: String { rawValue }
    var label: String {
        switch self {
        case .image: return Loc.t("Image", "Image")
        case .text:  return Loc.t("Texte", "Text")
        }
    }
}

/// Single source of truth for the studio. Holds the loaded source, the generated
/// variants, the starred set, and the optional Claude results.
@MainActor
final class AtelierStore: ObservableObject {
    // Mode + onboarding
    @Published var mode: WorkMode = .image
    @Published var showOnboarding: Bool
    @Published var showSettings = false

    // Key state (mirrors the Keychain).
    @Published var hasKey: Bool = Keychain.hasKey

    // Image mode
    @Published var sourceImage: NSImage?
    @Published var sourceFilename: String = ""
    @Published var imageVariants: [ImageVariant] = []
    @Published var selectedImageVariant: ImageVariant?
    @Published var starredImage: Set<UUID> = []
    @Published var isGeneratingImages = false

    // Text mode
    @Published var sourceText: String = ""
    @Published var textVariants: [TextVariant] = []
    @Published var selectedTextVariant: TextVariant?
    @Published var starredText: Set<UUID> = []
    @Published var isGeneratingAIText = false
    @Published var aiTextError: String?

    // La critique
    @Published var critique: AIFeatures.Critique?
    @Published var isCritiquing = false
    @Published var critiqueError: String?

    private let imageEngine = ImageMutationEngine()
    private let onboardingKey = "atelier.onboarded.v1"

    init() {
        showOnboarding = !UserDefaults.standard.bool(forKey: onboardingKey)
    }

    func dismissOnboarding() {
        UserDefaults.standard.set(true, forKey: onboardingKey)
        showOnboarding = false
    }

    func refreshKeyState() { hasKey = Keychain.hasKey }

    // MARK: - Image flow

    func loadImage(from url: URL) {
        guard let img = NSImage(contentsOf: url) else { return }
        sourceFilename = url.lastPathComponent
        load(image: img)
    }

    func load(image: NSImage) {
        sourceImage = image
        if sourceFilename.isEmpty { sourceFilename = "image" }
        critique = nil
        critiqueError = nil
        generateImageVariants()
    }

    func generateImageVariants() {
        guard let src = sourceImage, let png = src.pngData() else { return }
        isGeneratingImages = true
        imageVariants = []
        selectedImageVariant = nil
        starredImage = []
        // Run the deterministic pipeline off the main thread; `png` (Data) and
        // the Sendable engine cross the boundary cleanly under Swift 6.
        let engine = imageEngine
        Task.detached(priority: .userInitiated) {
            let variants = engine.mutate(pngData: png)
            await MainActor.run {
                self.imageVariants = variants
                self.isGeneratingImages = false
            }
        }
    }

    func toggleStarImage(_ v: ImageVariant) {
        if starredImage.contains(v.id) { starredImage.remove(v.id) }
        else { starredImage.insert(v.id) }
    }

    /// Export the chosen variant (full-res PNG) to a user-selected location.
    func exportImageVariant(_ v: ImageVariant) {
        guard let src = sourceImage,
              let full = imageEngine.renderFull(v.mistake, from: src),
              let data = full.pngData() else { return }
        let panel = NSSavePanel()
        panel.allowedContentTypes = [.png]
        let base = (sourceFilename as NSString).deletingPathExtension
        panel.nameFieldStringValue = "\(base)_\(v.mistake.rawValue).png"
        panel.canCreateDirectories = true
        if panel.runModal() == .OK, let url = panel.url {
            try? data.write(to: url)
        }
    }

    // MARK: - Text flow

    func generateTextVariants() {
        let trimmed = sourceText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        critique = nil
        critiqueError = nil
        aiTextError = nil
        // Local, deterministic — instant.
        textVariants = TextMutationEngine.mutate(trimmed)
        selectedTextVariant = nil
        starredText = []
    }

    /// Append the richer AI mutations (key required).
    func generateAITextVariants() {
        let trimmed = sourceText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty, hasKey else { return }
        isGeneratingAIText = true
        aiTextError = nil
        Task {
            do {
                let ai = try await AIFeatures.mutateText(trimmed)
                // Drop any previous AI variants, keep the local ones, append fresh AI.
                let locals = textVariants.filter { !$0.isAI }
                textVariants = locals + ai
            } catch {
                aiTextError = error.localizedDescription
            }
            isGeneratingAIText = false
        }
    }

    func toggleStarText(_ v: TextVariant) {
        if starredText.contains(v.id) { starredText.remove(v.id) }
        else { starredText.insert(v.id) }
    }

    func copyText(_ v: TextVariant) {
        let pb = NSPasteboard.general
        pb.clearContents()
        pb.setString(v.text, forType: .string)
    }

    // MARK: - La critique (key required)

    func runCritique() {
        guard hasKey else { return }
        isCritiquing = true
        critiqueError = nil
        critique = nil
        Task {
            do {
                switch mode {
                case .image:
                    guard !imageVariants.isEmpty else { isCritiquing = false; return }
                    let jpeg = sourceImage?.jpegData()
                    critique = try await AIFeatures.critiqueImage(jpeg: jpeg, variants: imageVariants)
                case .text:
                    let trimmed = sourceText.trimmingCharacters(in: .whitespacesAndNewlines)
                    guard !trimmed.isEmpty, !textVariants.isEmpty else { isCritiquing = false; return }
                    critique = try await AIFeatures.critiqueText(original: trimmed, variants: textVariants)
                }
            } catch {
                critiqueError = error.localizedDescription
            }
            isCritiquing = false
        }
    }
}
