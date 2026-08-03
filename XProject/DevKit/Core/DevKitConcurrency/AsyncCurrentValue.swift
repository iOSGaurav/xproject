import Foundation

/// A serialized, replay-latest async broadcaster.
///
/// Stores the most recent value and delivers it — plus every subsequent
/// update — to all active subscribers. A dependency-free, actor-isolated
/// replacement for `CurrentValueSubject` that fits the project's
/// Combine-free, async/await policy.
public actor AsyncCurrentValue<Element: Sendable> {
    private var current: Element
    private var continuations: [UUID: AsyncStream<Element>.Continuation] = [:]

    public init(_ initialValue: Element) {
        self.current = initialValue
    }

    /// The latest value.
    public var value: Element { current }

    /// Publishes a new value to every subscriber.
    public func send(_ newValue: Element) {
        current = newValue
        for continuation in continuations.values {
            continuation.yield(newValue)
        }
    }

    /// An async sequence that immediately replays the current value and then
    /// emits each future update until the consumer stops iterating.
    public func values() -> AsyncStream<Element> {
        AsyncStream { continuation in
            let id = UUID()
            continuations[id] = continuation
            continuation.yield(current)
            continuation.onTermination = { [weak self] _ in
                Task { await self?.removeContinuation(id) }
            }
        }
    }

    /// Finishes all active streams. Call during teardown to release consumers.
    public func finish() {
        for continuation in continuations.values {
            continuation.finish()
        }
        continuations.removeAll()
    }

    private func removeContinuation(_ id: UUID) {
        continuations[id] = nil
    }
}
