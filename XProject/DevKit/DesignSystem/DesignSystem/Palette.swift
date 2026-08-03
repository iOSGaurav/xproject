import SwiftUI

/// Semantic color tokens.
///
/// Colors are expressed by role, not by literal value, and map onto system
/// dynamic colors so light/dark mode and increased-contrast settings are
/// honored automatically. Never hard-code `Color(red:...)` in feature code —
/// reference a token here instead.
public enum Palette {
    // MARK: Text
    public static let primaryText = Color.primary
    public static let secondaryText = Color.secondary
    public static let tertiaryText = Color(nsColor: .tertiaryLabelColor)

    // MARK: Surfaces
    public static let windowBackground = Color(nsColor: .windowBackgroundColor)
    public static let contentBackground = Color(nsColor: .controlBackgroundColor)
    public static let elevatedSurface = Color(nsColor: .underPageBackgroundColor)
    public static let separator = Color(nsColor: .separatorColor)

    // MARK: Accent & interaction
    public static let accent = Color.accentColor
    public static let selection = Color.accentColor.opacity(0.15)

    // MARK: Status
    public static let success = Color.green
    public static let warning = Color.orange
    public static let danger = Color.red
    public static let info = Color.blue
    public static let neutral = Color.secondary
}
