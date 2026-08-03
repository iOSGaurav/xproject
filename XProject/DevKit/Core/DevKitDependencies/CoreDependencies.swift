import Foundation

// MARK: - Time

private enum TimeProviderKey: DependencyKey {
    static let liveValue: any TimeProvider = SystemTimeProvider()
    static let testValue: any TimeProvider = FixedTimeProvider(
        now: Date(timeIntervalSince1970: 0)
    )
}

public extension DependencyValues {
    /// The ambient clock. Injected everywhere in place of `Date()`.
    var time: any TimeProvider {
        get { self[TimeProviderKey.self] }
        set { self[TimeProviderKey.self] = newValue }
    }
}

// MARK: - Identifier generation

/// A source of fresh identifier strings, overridable for deterministic tests.
public struct IDGenerator: Sendable {
    private let generate: @Sendable () -> String

    public init(_ generate: @escaping @Sendable () -> String) {
        self.generate = generate
    }

    /// Produces the next identifier.
    public func callAsFunction() -> String { generate() }

    /// The production generator, backed by `UUID`.
    public static let live = IDGenerator { UUID().uuidString }

    /// A deterministic generator yielding `"id-0"`, `"id-1"`, … for tests.
    public static func incrementing() -> IDGenerator {
        let counter = Counter()
        return IDGenerator { "id-\(counter.next())" }
    }

    private final class Counter: @unchecked Sendable {
        private var value = 0
        private let lock = NSLock()
        func next() -> Int {
            lock.lock()
            defer { lock.unlock() }
            defer { value += 1 }
            return value
        }
    }
}

private enum IDGeneratorKey: DependencyKey {
    static let liveValue = IDGenerator.live
}

public extension DependencyValues {
    /// The ambient identifier generator.
    var idGenerator: IDGenerator {
        get { self[IDGeneratorKey.self] }
        set { self[IDGeneratorKey.self] = newValue }
    }
}
