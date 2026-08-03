import Foundation

/// A thread-safe recorder of values, for verifying interactions in tests.
///
/// Pass a spy's `record` into a stubbed collaborator, then assert on the
/// captured sequence. Being an actor, it is safe to share across concurrent
/// callers without additional synchronization.
public actor Spy<Value: Sendable> {
    public private(set) var recorded: [Value] = []

    public init() {}

    /// Appends a value to the recorded sequence.
    public func record(_ value: Value) {
        recorded.append(value)
    }

    /// The number of recorded values.
    public var count: Int { recorded.count }

    /// The most recently recorded value, if any.
    public var last: Value? { recorded.last }

    /// Whether any value has been recorded.
    public var wasCalled: Bool { !recorded.isEmpty }

    /// Clears all recorded values.
    public func reset() {
        recorded.removeAll()
    }
}
