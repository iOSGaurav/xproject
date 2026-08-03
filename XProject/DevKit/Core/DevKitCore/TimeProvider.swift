import Foundation

/// An abstraction over "the current instant."
///
/// Injecting time instead of calling `Date()` directly keeps time-dependent
/// logic deterministic and testable. Resolve the app-wide provider through the
/// dependency container rather than constructing one ad hoc.
public protocol TimeProvider: Sendable {
    /// The current wall-clock date.
    var now: Date { get }
}

/// The production clock, backed by the system wall clock.
public struct SystemTimeProvider: TimeProvider {
    public init() {}
    public var now: Date { Date() }
}

/// A frozen clock for deterministic tests and previews.
public struct FixedTimeProvider: TimeProvider {
    public let now: Date
    public init(now: Date) { self.now = now }
}
