import SwiftUI

/// The user-configurable appearance of the application.
///
/// A value type so it is trivially `Sendable`, diffable, and persistable. The
/// live theme is published into the environment via ``EnvironmentValues/theme``
/// and mutated from Settings.
public struct Theme: Equatable, Sendable {
    /// The requested light/dark behavior.
    public enum Appearance: String, Sendable, CaseIterable, Identifiable {
        case system
        case light
        case dark

        public var id: String { rawValue }

        /// The SwiftUI color scheme to force, or `nil` to follow the system.
        public var colorScheme: ColorScheme? {
            switch self {
            case .system: nil
            case .light: .light
            case .dark: .dark
            }
        }
    }

    public var appearance: Appearance
    /// The accent color as a hex string, resolved to a `Color` on demand.
    public var accentColorHex: String
    /// Whether to render Liquid Glass surfaces where the OS supports them.
    public var prefersLiquidGlass: Bool

    public init(
        appearance: Appearance = .system,
        accentColorHex: String = "#0A84FF",
        prefersLiquidGlass: Bool = true
    ) {
        self.appearance = appearance
        self.accentColorHex = accentColorHex
        self.prefersLiquidGlass = prefersLiquidGlass
    }

    /// The resolved accent color.
    public var accentColor: Color {
        Color(hex: accentColorHex)
    }

    public static let `default` = Theme()
}

public extension EnvironmentValues {
    /// The active theme. Read with `@Environment(\.theme)`.
    @Entry var theme: Theme = .default
}
