import Foundation

/// The tools offered in the Accessibility section.
public enum AccessibilityTool: String, Sendable, CaseIterable, Identifiable {
    case contrast
    case audit
    case status

    public var id: String { rawValue }

    public var title: String {
        switch self {
        case .contrast: "Contrast Checker"
        case .audit: "Palette Audit"
        case .status: "System Status"
        }
    }

    public var systemImage: String {
        switch self {
        case .contrast: "circle.lefthalf.filled"
        case .audit: "checklist"
        case .status: "accessibility"
        }
    }

    public var detail: String {
        switch self {
        case .contrast: "Check any two colors against WCAG."
        case .audit: "Score the design-system palette."
        case .status: "Live accessibility settings."
        }
    }
}

/// WCAG contrast math over sRGB colors.
///
/// Implements the [WCAG 2.1 relative luminance and contrast ratio](https://www.w3.org/TR/WCAG21/#dfn-contrast-ratio)
/// definitions exactly, so results match published accessibility tooling.
public enum ContrastCalculator {
    /// An sRGB color with components in `0...1`.
    public struct RGB: Sendable, Hashable {
        public let red: Double
        public let green: Double
        public let blue: Double

        public init(red: Double, green: Double, blue: Double) {
            self.red = red
            self.green = green
            self.blue = blue
        }
    }

    public static func relativeLuminance(_ color: RGB) -> Double {
        func linear(_ component: Double) -> Double {
            component <= 0.03928 ? component / 12.92 : pow((component + 0.055) / 1.055, 2.4)
        }
        return 0.2126 * linear(color.red)
            + 0.7152 * linear(color.green)
            + 0.0722 * linear(color.blue)
    }

    public static func ratio(_ first: RGB, _ second: RGB) -> Double {
        let l1 = relativeLuminance(first)
        let l2 = relativeLuminance(second)
        let lighter = max(l1, l2)
        let darker = min(l1, l2)
        return (lighter + 0.05) / (darker + 0.05)
    }
}

/// The outcome of a contrast comparison against the WCAG thresholds.
public struct ContrastResult: Sendable, Hashable {
    public let ratio: Double

    public init(ratio: Double) {
        self.ratio = ratio
    }

    /// Normal text, AA (4.5:1) and AAA (7:1).
    public var passesAANormal: Bool { ratio >= 4.5 }
    public var passesAAANormal: Bool { ratio >= 7 }
    /// Large text (≥ 18pt, or 14pt bold): AA (3:1) and AAA (4.5:1).
    public var passesAALarge: Bool { ratio >= 3 }
    public var passesAAALarge: Bool { ratio >= 4.5 }
    /// UI components and graphical objects: 3:1.
    public var passesUIComponents: Bool { ratio >= 3 }

    public var formattedRatio: String { String(format: "%.2f:1", ratio) }

    /// A short overall grade for the ratio.
    public var grade: String {
        if passesAAANormal { return "AAA" }
        if passesAANormal { return "AA" }
        if passesAALarge { return "AA Large" }
        return "Fail"
    }
}
