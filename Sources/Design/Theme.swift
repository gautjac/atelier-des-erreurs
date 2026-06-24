import SwiftUI

/// Darkroom / mutation-lab aesthetic. Near-black base, a single vivid "mutation"
/// accent (electric magenta), a secondary "approval" accent (chartreuse), and
/// monospace labels on the mistake tiles. High-contrast gallery feel.
enum Theme {
    // Base surfaces — near-black, warm-to-cool darkroom values.
    static let base = Color(red: 0.043, green: 0.043, blue: 0.051)        // #0B0B0D
    static let surface = Color(red: 0.078, green: 0.078, blue: 0.090)     // #141417
    static let surfaceRaised = Color(red: 0.110, green: 0.110, blue: 0.125)
    static let hairline = Color(white: 1.0, opacity: 0.08)
    static let hairlineStrong = Color(white: 1.0, opacity: 0.16)

    // Accents.
    static let mutation = Color(red: 1.0, green: 0.075, blue: 0.612)      // electric magenta #FF139C
    static let approval = Color(red: 0.745, green: 1.0, blue: 0.090)      // chartreuse #BEFF17

    // Text.
    static let ink = Color(white: 0.96)
    static let inkDim = Color(white: 0.62)
    static let inkFaint = Color(white: 0.40)

    // Type.
    static func mono(_ size: CGFloat, weight: Font.Weight = .regular) -> Font {
        .system(size: size, weight: weight, design: .monospaced)
    }
    static func display(_ size: CGFloat, weight: Font.Weight = .bold) -> Font {
        .system(size: size, weight: weight, design: .default)
    }

    static let corner: CGFloat = 6
    static let tileCorner: CGFloat = 4
}

extension View {
    /// A thin mutation-lab hairline border.
    func labBorder(_ color: Color = Theme.hairline, width: CGFloat = 1) -> some View {
        overlay(
            RoundedRectangle(cornerRadius: Theme.corner, style: .continuous)
                .strokeBorder(color, lineWidth: width)
        )
    }
}
