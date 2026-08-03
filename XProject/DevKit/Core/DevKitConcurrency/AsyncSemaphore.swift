import Foundation

/// An async counting semaphore that bounds concurrency **without blocking a
/// thread**.
///
/// Unlike `DispatchSemaphore`, waiting here suspends the calling task and frees
/// its thread for other work — safe to use from within structured concurrency.
/// Use it to cap fan-out, e.g. limiting simultaneous network or git operations.
public actor AsyncSemaphore {
    private var availablePermits: Int
    private var waiters: [CheckedContinuation<Void, Never>] = []

    public init(permits: Int) {
        precondition(permits >= 0, "A semaphore requires a non-negative permit count.")
        self.availablePermits = permits
    }

    /// Acquires a permit, suspending until one is available.
    public func wait() async {
        if availablePermits > 0 {
            availablePermits -= 1
            return
        }
        await withCheckedContinuation { continuation in
            waiters.append(continuation)
        }
    }

    /// Releases a permit, resuming the longest-waiting task if any.
    public func signal() {
        if waiters.isEmpty {
            availablePermits += 1
        } else {
            let next = waiters.removeFirst()
            next.resume()
        }
    }

    /// Runs `operation` while holding exactly one permit, always releasing it.
    public func withPermit<T: Sendable>(
        _ operation: @Sendable () async throws -> T
    ) async rethrows -> T {
        await wait()
        defer { signal() }
        return try await operation()
    }
}
