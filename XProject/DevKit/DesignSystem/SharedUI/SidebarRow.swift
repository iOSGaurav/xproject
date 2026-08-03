import SwiftUI

/// A consistent sidebar entry: an SF Symbol, a title, and an optional count
/// badge. Designed to sit inside a `List` so the trailing badge and selection
/// styling render natively.
public struct SidebarRow: View {
    private let title: String
    private let systemImage: String
    private let badgeCount: Int?

    public init(title: String, systemImage: String, badgeCount: Int? = nil) {
        self.title = title
        self.systemImage = systemImage
        self.badgeCount = badgeCount
    }

    public var body: some View {
        Label(title, systemImage: systemImage)
            .badge(badgeCount ?? 0)
            .accessibilityLabel(accessibilityLabel)
    }

    private var accessibilityLabel: String {
        if let badgeCount, badgeCount > 0 {
            return "\(title), \(badgeCount) items"
        }
        return title
    }
}
