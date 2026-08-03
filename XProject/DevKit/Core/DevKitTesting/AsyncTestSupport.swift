import Foundation

/// Utilities for asserting on asynchronous state without arbitrary sleeps.
public enum AsyncTestSupport {
    /// Polls `condition` until it becomes `true` or `timeout` elapses.
    ///
    /// Returns `true` if the condition was satisfied in time. Prefer this over
    /// fixed `Task.sleep` delays, which are both slower and flakier.
    public static func poll(
        timeout: Duration = .seconds(2),
        interval: Duration = .milliseconds(20),
        until condition: @Sendable () async -> Bool
    ) async -> Bool {
        let clock = ContinuousClock()
        let deadline = clock.now.advanced(by: timeout)
        while clock.now < deadline {
            if await condition() {
                return true
            }
            try? await Task.sleep(for: interval)
        }
        return await condition()
    }
}
