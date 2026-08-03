import SwiftUI

/// A small, uppercased section header for grouping content within panels and
/// inspectors, matching the visual weight of native macOS group titles.
public struct SectionHeader: View {
    private let title: String
    private let systemImage: String?

    public init(_ title: String, systemImage: String? = nil) {
        self.title = title
        self.systemImage = systemImage
    }

    public var body: some View {
        HStack(spacing: Spacing.xSmall) {
            if let systemImage {
                Image(systemName: systemImage)
            }
            Text(title)
                .textCase(.uppercase)
        }
        .font(Typography.caption.weight(.semibold))
        .foregroundStyle(Palette.secondaryText)
        .accessibilityAddTraits(.isHeader)
    }
}
