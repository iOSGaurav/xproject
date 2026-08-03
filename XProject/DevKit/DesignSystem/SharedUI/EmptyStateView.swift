import SwiftUI

/// A standardized empty state built on `ContentUnavailableView`.
///
/// Optionally offers a primary call-to-action. Use whenever a list, search, or
/// panel has no content to show, so every "nothing here yet" moment looks and
/// behaves the same.
public struct EmptyStateView: View {
    private let title: String
    private let systemImage: String
    private let message: String?
    private let actionTitle: String?
    private let action: (() -> Void)?

    public init(
        title: String,
        systemImage: String,
        message: String? = nil,
        actionTitle: String? = nil,
        action: (() -> Void)? = nil
    ) {
        self.title = title
        self.systemImage = systemImage
        self.message = message
        self.actionTitle = actionTitle
        self.action = action
    }

    public var body: some View {
        ContentUnavailableView {
            Label(title, systemImage: systemImage)
        } description: {
            if let message {
                Text(message)
            }
        } actions: {
            if let actionTitle, let action {
                Button(actionTitle, action: action)
                    .buttonStyle(.borderedProminent)
            }
        }
    }
}

#Preview {
    EmptyStateView(
        title: "No Repositories",
        systemImage: "folder.badge.plus",
        message: "Add a repository to start tracking its status here.",
        actionTitle: "Add Repository",
        action: {}
    )
}
