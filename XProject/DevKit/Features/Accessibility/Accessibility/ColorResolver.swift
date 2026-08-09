import AppKit
import SwiftUI

/// Resolves a SwiftUI `Color` to concrete sRGB components.
///
/// Dynamic colors (system colors, semantic tokens) resolve differently per
/// appearance, so an optional `NSAppearance` selects the light or dark variant —
/// which is what lets the palette audit grade both modes.
@MainActor
public enum ColorResolver {
    public static func components(
        of color: Color,
        appearance: NSAppearance? = nil
    ) -> ContrastCalculator.RGB? {
        let nsColor = NSColor(color)
        var resolved: ContrastCalculator.RGB?

        let resolve = {
            guard let srgb = nsColor.usingColorSpace(.sRGB) else { return }
            resolved = ContrastCalculator.RGB(
                red: Double(srgb.redComponent),
                green: Double(srgb.greenComponent),
                blue: Double(srgb.blueComponent)
            )
        }

        if let appearance {
            appearance.performAsCurrentDrawingAppearance(resolve)
        } else {
            resolve()
        }
        return resolved
    }

    /// Convenience: the contrast result between two colors resolved in the same
    /// appearance, or `nil` if either color can't be resolved to sRGB.
    public static func contrast(
        foreground: Color,
        background: Color,
        appearance: NSAppearance? = nil
    ) -> ContrastResult? {
        guard let foreground = components(of: foreground, appearance: appearance),
              let background = components(of: background, appearance: appearance)
        else {
            return nil
        }
        return ContrastResult(ratio: ContrastCalculator.ratio(foreground, background))
    }
}
