import Foundation
import OSLog

/// A thin wrapper over `OSSignposter` for measuring the duration of intervals.
///
/// Intervals show up in Instruments' os_signpost track, making it easy to spot
/// slow git operations, plugin loads, or network calls without hand-rolled
/// timing. Zero cost when signpost logging is disabled.
public struct PerformanceTracer: Sendable {
    private let signposter: OSSignposter

    public init(category: DevKitLogger.Category) {
        self.signposter = OSSignposter(
            subsystem: DevKitLogger.subsystem,
            category: category.rawValue
        )
    }

    /// Measures a synchronous operation as a signpost interval.
    public func measure<T>(_ name: StaticString, _ operation: () throws -> T) rethrows -> T {
        let state = signposter.beginInterval(name)
        defer { signposter.endInterval(name, state) }
        return try operation()
    }

    /// Measures an asynchronous operation as a signpost interval.
    public func measure<T>(
        _ name: StaticString,
        _ operation: () async throws -> T
    ) async rethrows -> T {
        let state = signposter.beginInterval(name)
        defer { signposter.endInterval(name, state) }
        return try await operation()
    }
}
