import SwiftUI

/// Renders every phase of a ``Loadable`` value with a single, consistent
/// treatment: a centered spinner while loading, the provided content once
/// loaded, and an ``ErrorStateView`` on failure.
///
/// This keeps view models free of presentation branching — they expose a
/// `Loadable`, and this view decides how each state looks.
public struct LoadableView<Value: Sendable, Content: View>: View {
    private let state: Loadable<Value>
    private let retry: (() -> Void)?
    private let content: (Value) -> Content

    public init(
        _ state: Loadable<Value>,
        retry: (() -> Void)? = nil,
        @ViewBuilder content: @escaping (Value) -> Content
    ) {
        self.state = state
        self.retry = retry
        self.content = content
    }

    public var body: some View {
        switch state {
        case .idle, .loading:
            ProgressView()
                .controlSize(.large)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .accessibilityLabel("Loading")
        case let .loaded(value):
            content(value)
        case let .failed(error):
            ErrorStateView(error: error, retry: retry)
        }
    }
}
