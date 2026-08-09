import Foundation

/// The tools offered in the SwiftUI Tools section — a live design-system
/// explorer.
public enum SwiftUITool: String, Sendable, CaseIterable, Identifiable {
    case symbols
    case colors
    case typography
    case spacing
    case preview

    public var id: String { rawValue }

    public var title: String {
        switch self {
        case .symbols: "SF Symbols"
        case .colors: "Colors"
        case .typography: "Typography"
        case .spacing: "Spacing & Radius"
        case .preview: "Preview Canvas"
        }
    }

    public var systemImage: String {
        switch self {
        case .symbols: "star.circle"
        case .colors: "paintpalette"
        case .typography: "textformat"
        case .spacing: "ruler"
        case .preview: "rectangle.on.rectangle"
        }
    }

    public var detail: String {
        switch self {
        case .symbols: "Browse and copy SF Symbols."
        case .colors: "Design-system color tokens."
        case .typography: "Type ramp with Dynamic Type."
        case .spacing: "The spacing and radius scale."
        case .preview: "Light/dark, Dynamic Type, and RTL."
        }
    }
}
