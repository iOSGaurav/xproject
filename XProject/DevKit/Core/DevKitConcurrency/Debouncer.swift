import Foundation

/// Coalesces a burst of calls into a single action fired after a quiet period.
///
/// Ideal for search-as-you-type, live validation, and autosave. Each `call`
/// cancels the previously-scheduled action, so the work runs only once the
/// caller pauses for `interval`.
public actor Debouncer {
    private let interval: Duration
    private var pending: Task<Void, Never>?

    public init(interval: Duration) {
        self.interval = interval
    }

    /// Schedules `action`, cancelling any previously-scheduled invocation.
    public func call(_ action: @Sendable @escaping () async -> Void) {
        pending?.cancel()
        pending = Task { [interval] in
            try? await Task.sleep(for: interval)
            guard !Task.isCancelled else { return }
            await action()
        }
    }

    /// Cancels any pending action without running it.
    public func cancel() {
        pending?.cancel()
        pending = nil
    }
}
