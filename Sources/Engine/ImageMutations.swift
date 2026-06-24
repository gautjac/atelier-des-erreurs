import Foundation
import CoreImage
import CoreImage.CIFilterBuiltins
import AppKit

/// The ten "productive mistakes" the studio inflicts on an image. Each is a
/// deterministic Core Image transform — no randomness, no network — so the same
/// source always yields the same gallery. Each carries a monospace label and a
/// one-line provocation explaining the mistake.
enum ImageMistake: String, CaseIterable, Identifiable, Codable {
    case offCenterCrop
    case desaturate
    case filmGrain
    case dutchRotate
    case hueShift
    case invert
    case posterize
    case extremeContrast
    case bloom
    case blurThenSharpen

    var id: String { rawValue }

    /// Monospace tile label, e.g. "CADRAGE / 01".
    var code: String {
        switch self {
        case .offCenterCrop:    return "CADRAGE·HORS·CENTRE"
        case .desaturate:       return "DÉSATURÉ"
        case .filmGrain:        return "GRAIN·LOURD"
        case .dutchRotate:      return "PLAN·HOLLANDAIS"
        case .hueShift:         return "TEINTE·DÉCALÉE"
        case .invert:           return "INVERSÉ"
        case .posterize:        return "POSTÉRISÉ"
        case .extremeContrast:  return "CONTRASTE·EXTRÊME"
        case .bloom:            return "SUREXPOSITION"
        case .blurThenSharpen:  return "FLOU·PUIS·SURPIQÛRE"
        }
    }

    /// FR-first provocation — why the mistake might be secretly better.
    var rationale: String {
        switch self {
        case .offCenterCrop:
            return Loc.t("Le sujet collé au bord. L'air vide fait le travail.",
                         "Subject shoved to the edge. The empty air does the work.")
        case .desaturate:
            return Loc.t("Sans couleur, il ne reste que la forme. Plus dure, plus vraie.",
                         "Strip the color and only the shape survives. Harder, truer.")
        case .filmGrain:
            return Loc.t("Le grain salit l'image — et lui donne une mémoire.",
                         "Grain dirties the image — and gives it a memory.")
        case .dutchRotate:
            return Loc.t("Le monde penche. L'inconfort, c'est l'intention.",
                         "The world tilts. The discomfort is the point.")
        case .hueShift:
            return Loc.t("Les couleurs mentent. Un mensonge cohérent devient un style.",
                         "The colors lie. A consistent lie becomes a style.")
        case .invert:
            return Loc.t("Le négatif. Ce que tu fuyais devient le sujet.",
                         "The negative. What you avoided becomes the subject.")
        case .posterize:
            return Loc.t("Moins de tons, plus d'affirmation. L'affiche, pas la photo.",
                         "Fewer tones, more assertion. The poster, not the photo.")
        case .extremeContrast:
            return Loc.t("Tout ou rien. Les demi-teintes étaient de la lâcheté.",
                         "All or nothing. The midtones were cowardice.")
        case .bloom:
            return Loc.t("Trop de lumière. L'image déborde de son cadre.",
                         "Too much light. The image spills past its frame.")
        case .blurThenSharpen:
            return Loc.t("Flou puis re-piqué : le détail revient faux, halluciné.",
                         "Blurred then re-sharpened: the detail returns false, hallucinated.")
        }
    }
}

/// One generated variant: the mistake it embodies plus its rendered bitmap.
/// `@unchecked Sendable` because the immutable `NSImage` it carries is only ever
/// read once it crosses back to the main actor (it is never mutated).
struct ImageVariant: Identifiable, @unchecked Sendable {
    let id = UUID()
    let mistake: ImageMistake
    let image: NSImage
}

/// Deterministic Core Image pipeline. Reuses one CIContext for the whole run.
/// `CIContext` is documented thread-safe, so the engine is safe to share across
/// the main actor and a detached worker.
final class ImageMutationEngine: @unchecked Sendable {
    private let ctx: CIContext

    init() {
        // Hardware context; the same input yields a stable gallery for a given
        // machine (the "deterministic" promise — no randomness in the pipeline).
        self.ctx = CIContext(options: [.useSoftwareRenderer: false])
    }

    /// Generate every productive mistake from the given source PNG/TIFF bytes.
    /// Taking `Data` (Sendable) keeps the off-main-actor call race-free under
    /// Swift 6 strict concurrency.
    func mutate(pngData: Data) -> [ImageVariant] {
        guard let ci = CIImage(data: pngData) else { return [] }
        let fallback = NSSize(width: ci.extent.width, height: ci.extent.height)
        return ImageMistake.allCases.compactMap { mistake in
            guard let out = apply(mistake, to: ci),
                  let ns = render(out, fallbackSize: fallback) else { return nil }
            return ImageVariant(mistake: mistake, image: ns)
        }
    }

    /// Convenience for callers holding an `NSImage` (e.g. previews/tests).
    func mutate(_ source: NSImage) -> [ImageVariant] {
        guard let data = source.pngData() else { return [] }
        return mutate(pngData: data)
    }

    /// Render a single mistake at full resolution (used for export + before/after).
    func renderFull(_ mistake: ImageMistake, from source: NSImage) -> NSImage? {
        guard let ci = source.ciImage(), let out = apply(mistake, to: ci) else { return nil }
        return render(out, fallbackSize: source.size)
    }

    // MARK: - Transforms

    private func apply(_ mistake: ImageMistake, to image: CIImage) -> CIImage? {
        switch mistake {
        case .offCenterCrop:    return offCenterCrop(image)
        case .desaturate:       return desaturate(image)
        case .filmGrain:        return filmGrain(image)
        case .dutchRotate:      return dutchRotate(image)
        case .hueShift:         return hueShift(image)
        case .invert:           return invert(image)
        case .posterize:        return posterize(image)
        case .extremeContrast:  return extremeContrast(image)
        case .bloom:            return bloom(image)
        case .blurThenSharpen:  return blurThenSharpen(image)
        }
    }

    private func offCenterCrop(_ image: CIImage) -> CIImage? {
        // Aggressive crop pinning the subject to the lower-left third, then scale
        // back to the original extent so tiles stay comparable.
        let e = image.extent
        let cropW = e.width * 0.55
        let cropH = e.height * 0.55
        // Pin toward bottom-left so the "subject" is shoved off-center.
        let rect = CGRect(x: e.minX + e.width * 0.04,
                          y: e.minY + e.height * 0.04,
                          width: cropW, height: cropH)
        let cropped = image.cropped(to: rect)
        let scaleX = e.width / cropW
        let scaleY = e.height / cropH
        let scaled = cropped
            .transformed(by: CGAffineTransform(translationX: -rect.minX, y: -rect.minY))
            .transformed(by: CGAffineTransform(scaleX: scaleX, y: scaleY))
        return scaled.cropped(to: CGRect(origin: .zero, size: e.size))
    }

    private func desaturate(_ image: CIImage) -> CIImage? {
        let f = CIFilter.colorControls()
        f.inputImage = image
        f.saturation = 0
        f.contrast = 1.05
        return f.outputImage
    }

    private func filmGrain(_ image: CIImage) -> CIImage? {
        // Deterministic value-noise grain composited over a slightly crushed image.
        let e = image.extent
        let noise = CIFilter.randomGenerator().outputImage?
            .cropped(to: e)
        let mono = noise.flatMap { n -> CIImage? in
            let g = CIFilter.colorControls()
            g.inputImage = n
            g.saturation = 0
            g.brightness = -0.15
            g.contrast = 1.0
            return g.outputImage
        }
        guard let grain = mono else { return image }
        // Soft-light-ish blend: multiply grain influence onto the base.
        let blend = CIFilter.overlayBlendMode()
        blend.inputImage = grain.applyingFilter("CIColorMatrix", parameters: [
            "inputAVector": CIVector(x: 0, y: 0, z: 0, w: 0.55) // 55% opacity grain
        ])
        blend.backgroundImage = image
        return blend.outputImage?.cropped(to: e)
    }

    private func dutchRotate(_ image: CIImage) -> CIImage? {
        let e = image.extent
        let angle = CGFloat(12.0 * .pi / 180.0) // 12° dutch tilt
        let center = CGPoint(x: e.midX, y: e.midY)
        let t = CGAffineTransform(translationX: center.x, y: center.y)
            .rotated(by: angle)
            .translatedBy(x: -center.x, y: -center.y)
        let rotated = image.transformed(by: t)
        // Clamp + crop back to original frame so the tilt reveals dark corners
        // rather than transparency.
        let bg = CIImage(color: CIColor(red: 0.04, green: 0.04, blue: 0.05))
            .cropped(to: e)
        let comp = CIFilter.sourceOverCompositing()
        comp.inputImage = rotated
        comp.backgroundImage = bg
        return comp.outputImage?.cropped(to: e)
    }

    private func hueShift(_ image: CIImage) -> CIImage? {
        let f = CIFilter.hueAdjust()
        f.inputImage = image
        f.angle = Float(2.4) // ~137° shift, a bold but coherent lie
        return f.outputImage
    }

    private func invert(_ image: CIImage) -> CIImage? {
        image.applyingFilter("CIColorInvert")
    }

    private func posterize(_ image: CIImage) -> CIImage? {
        let f = CIFilter.colorPosterize()
        f.inputImage = image
        f.levels = 4
        return f.outputImage
    }

    private func extremeContrast(_ image: CIImage) -> CIImage? {
        let f = CIFilter.colorControls()
        f.inputImage = image
        f.contrast = 2.4
        f.brightness = -0.05
        f.saturation = 1.15
        return f.outputImage
    }

    private func bloom(_ image: CIImage) -> CIImage? {
        let e = image.extent
        // Push exposure, then bloom the highlights into a glow.
        let exposed = image.applyingFilter("CIExposureAdjust", parameters: ["inputEV": 1.1])
        let f = CIFilter.bloom()
        f.inputImage = exposed
        f.radius = Float(min(e.width, e.height) * 0.04)
        f.intensity = 1.2
        return f.outputImage?.cropped(to: e)
    }

    private func blurThenSharpen(_ image: CIImage) -> CIImage? {
        let e = image.extent
        let clamped = image.clampedToExtent()
        let blurred = clamped.applyingFilter("CIGaussianBlur",
                                             parameters: ["inputRadius": 6.0])
            .cropped(to: e)
        let sharp = CIFilter.sharpenLuminance()
        sharp.inputImage = blurred
        sharp.sharpness = 2.2
        sharp.radius = 4.0
        return sharp.outputImage?.cropped(to: e)
    }

    // MARK: - Rendering

    private func render(_ image: CIImage, fallbackSize: NSSize) -> NSImage? {
        let extent = image.extent.isInfinite
            ? CGRect(origin: .zero, size: fallbackSize)
            : image.extent
        guard let cg = ctx.createCGImage(image, from: extent) else { return nil }
        return NSImage(cgImage: cg, size: NSSize(width: extent.width, height: extent.height))
    }
}

extension NSImage {
    /// Convert to a CIImage in a way that survives the App Sandbox + multiple reps.
    func ciImage() -> CIImage? {
        if let tiff = tiffRepresentation,
           let bitmap = NSBitmapImageRep(data: tiff),
           let cg = bitmap.cgImage {
            return CIImage(cgImage: cg)
        }
        return nil
    }

    /// PNG bytes for export / Claude upload.
    func pngData() -> Data? {
        guard let tiff = tiffRepresentation,
              let rep = NSBitmapImageRep(data: tiff) else { return nil }
        return rep.representation(using: .png, properties: [:])
    }

    /// Downscaled JPEG for the (optional) Claude vision call — keeps tokens small.
    func jpegData(maxEdge: CGFloat = 768, quality: CGFloat = 0.7) -> Data? {
        let longEdge = max(size.width, size.height)
        let scale = longEdge > maxEdge ? maxEdge / longEdge : 1
        let target = NSSize(width: size.width * scale, height: size.height * scale)
        let resized = NSImage(size: target)
        resized.lockFocus()
        draw(in: NSRect(origin: .zero, size: target))
        resized.unlockFocus()
        guard let tiff = resized.tiffRepresentation,
              let rep = NSBitmapImageRep(data: tiff) else { return nil }
        return rep.representation(using: .jpeg, properties: [.compressionFactor: quality])
    }
}
