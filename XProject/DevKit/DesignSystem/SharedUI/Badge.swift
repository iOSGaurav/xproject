import SwiftUI

/// A compact, tinted capsule label for statuses, counts, and tags.
public struct Badge: View {
    private let text: String
    private let systemImage: String?
    private let tint: Color

    public init(_ text: String, systemImage: String? = nil, tint: Color = Palette.accent) {
        self.text = text
        self.systemImage = systemImage
        self.tint = tint
    }

    public var body: some View {
        HStack(spacing: Spacing.xSmall) {
            if let systemImage {
                Image(systemName: systemImage)
            }
            Text(text)
        }
        .font(Typography.caption.weight(.medium))
        .foregroundStyle(tint)
        .padding(.horizontal, Spacing.small)
        .padding(.vertical, Spacing.xxSmall)
        .background(tint.opacity(0.15), in: Capsule())
        .accessibilityElement(children: .combine)
    }
}

#Preview {
    HStack {
        Badge("Swift 6")
        Badge("main", systemImage: "arrow.triangle.branch", tint: Palette.info)
        Badge("3 issues", systemImage: "exclamationmark.triangle", tint: Palette.warning)
    }
    .padding()
}
