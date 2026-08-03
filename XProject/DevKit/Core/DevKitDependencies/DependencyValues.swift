import Foundation

/// A type-safe bag of resolved dependencies.
///
/// Values are stored keyed by their ``DependencyKey`` type. Reading a key that
/// has not been overridden returns its `liveValue`, so the container always has
/// a complete, valid graph with zero configuration.
public struct DependencyValues: Sendable {
    private var storage: [ObjectIdentifier: any Sendable] = [:]

    public init() {}

    public subscript<Key: DependencyKey>(key: Key.Type) -> Key.Value {
        get {
            if let value = storage[ObjectIdentifier(key)] as? Key.Value {
                return value
            }
            return Key.liveValue
        }
        set {
            storage[ObjectIdentifier(key)] = newValue
        }
    }
}

/// Holds the ambient ``DependencyValues`` for the current task tree.
///
/// The value is task-local, so overrides applied via ``withDependencies(_:operation:)``
/// are scoped precisely to the work inside that closure and never leak across
/// concurrent tasks — the property that makes dependency injection here safe
/// under strict concurrency.
public enum DependencyContext {
    @TaskLocal public static var values = DependencyValues()
}

/// Reads a dependency from the current context.
///
/// ```swift
/// @Dependency(\.time) private var time
/// // ...
/// let stamp = time.now
/// ```
///
/// Resolution is dynamic: the value reflects whatever override is in effect on
/// the task at the moment of access, which is what makes test substitution work.
@propertyWrapper
public struct Dependency<Value: Sendable> {
    private let keyPath: KeyPath<DependencyValues, Value>

    public init(_ keyPath: KeyPath<DependencyValues, Value>) {
        self.keyPath = keyPath
    }

    public var wrappedValue: Value {
        DependencyContext.values[keyPath: keyPath]
    }
}

/// Runs `operation` with a locally-mutated dependency graph.
///
/// Overrides apply only for the dynamic extent of `operation` and are unwound
/// automatically afterward.
public func withDependencies<R>(
    _ mutate: (inout DependencyValues) -> Void,
    operation: () throws -> R
) rethrows -> R {
    var overridden = DependencyContext.values
    mutate(&overridden)
    return try DependencyContext.$values.withValue(overridden, operation: operation)
}

/// Async variant of ``withDependencies(_:operation:)``.
public func withDependencies<R>(
    _ mutate: (inout DependencyValues) -> Void,
    operation: () async throws -> R
) async rethrows -> R {
    var overridden = DependencyContext.values
    mutate(&overridden)
    return try await DependencyContext.$values.withValue(overridden, operation: operation)
}
