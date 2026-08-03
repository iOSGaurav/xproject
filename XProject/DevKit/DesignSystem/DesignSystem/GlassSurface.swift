import SwiftUI

public extension View {
    /// Applies a Liquid Glass surface behind the view, with a graceful fallback.
    ///
    /// On macOS 26+ this uses the system ``glassEffect(_:in:)`` material. On
    /// earlier systems it falls back to a `.regularMaterial` fill in the same
    /// shape, so panels look correct across the whole macOS 15+ support range
    /// without any call-site branching.
    ///
    /// - Parameters:
    ///   - cornerRadius: The corner radius of the surface shape.
    ///   - tint: Optional tint suggesting prominence (macOS 26+ only).
    @ViewBuilder
    func glassSurface(
        cornerRadius: CGFloat = Radius.medium,
        tint: Color? = nil
    ) -> some View {
        if #available(macOS 26.0, *) {
            self.glassEffect(
                Self.resolvedGlass(tint: tint),
                in: .rect(cornerRadius: cornerRadius)
            )
        } else {
            self.background(
                .regularMaterial,
                in: .rect(cornerRadius: cornerRadius)
            )
        }
    }

    @available(macOS 26.0, *)
    private static func resolvedGlass(tint: Color?) -> Glass {
        if let tint {
            return Glass.regular.tint(tint)
        }
        return Glass.regular
    }
}

/// A rounded container that hosts primary content on a Liquid Glass surface.
///
/// Use for cards, panels, and inspector groupings so every elevated surface in
/// the app shares one consistent material and radius.
public struct GlassCard<Content: View>: View {
    private let cornerRadius: CGFloat
    private let padding: CGFloat
    private let content: Content

    public init(
        cornerRadius: CGFloat = Radius.large,
        padding: CGFloat = Spacing.large,
        @ViewBuilder content: () -> Content
    ) {
        self.cornerRadius = cornerRadius
        self.padding = padding
        self.content = content()
    }

    public var body: some View {
        content
            .padding(padding)
            .glassSurface(cornerRadius: cornerRadius)
    }
}
