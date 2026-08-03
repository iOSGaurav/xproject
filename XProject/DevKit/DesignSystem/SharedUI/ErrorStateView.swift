import SwiftUI

/// A standardized failure state that renders any ``DevKitError`` and offers an
/// optional retry, surfacing the error's user-facing ``DevKitError/message``.
public struct ErrorStateView: View {
    private let error: any DevKitError
    private let retry: (() -> Void)?

    public init(error: any DevKitError, retry: (() -> Void)? = nil) {
        self.error = error
        self.retry = retry
    }

    public var body: some View {
        ContentUnavailableView {
            Label("Something Went Wrong", systemImage: "exclamationmark.triangle")
        } description: {
            Text(error.message)
        } actions: {
            if let retry, error.isRetryable {
                Button("Try Again", action: retry)
                    .buttonStyle(.borderedProminent)
            }
        }
        .accessibilityElement(children: .combine)
        .accessibilityLabel("Error: \(error.message)")
    }
}
