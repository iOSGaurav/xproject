import SwiftUI

/// Semantic font tokens.
///
/// All tokens derive from Dynamic Type text styles so text scales with the
/// user's preferred size automatically — a hard requirement for the app's
/// accessibility goals. Use ``Typography/code`` for anything monospaced.
public enum Typography {
    public static let largeTitle = Font.largeTitle
    public static let title = Font.title2
    public static let headline = Font.headline
    public static let body = Font.body
    public static let callout = Font.callout
    public static let subheadline = Font.subheadline
    public static let footnote = Font.footnote
    public static let caption = Font.caption

    /// Monospaced body text for code, hashes, and identifiers. Still scales
    /// with Dynamic Type because it is built from the `.body` text style.
    public static let code = Font.system(.body, design: .monospaced)

    /// Small monospaced text for inline tokens and metadata.
    public static let codeSmall = Font.system(.caption, design: .monospaced)
}
