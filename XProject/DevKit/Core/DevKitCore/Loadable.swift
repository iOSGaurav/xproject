import Foundation

/// The canonical state of an asynchronously-loaded value.
///
/// View models expose `Loadable` so views can render every phase — idle,
/// in-flight, success, failure — from a single, exhaustive source of truth
/// instead of juggling separate `isLoading` / `error` / `value` fields.
public enum Loadable<Value: Sendable>: Sendable {
    case idle
    case loading
    case loaded(Value)
    case failed(any DevKitError)

    /// The successfully-loaded value, if present.
    public var value: Value? {
        guard case let .loaded(value) = self else { return nil }
        return value
    }

    /// The failure, if the load failed.
    public var error: (any DevKitError)? {
        guard case let .failed(error) = self else { return nil }
        return error
    }

    public var isLoading: Bool {
        if case .loading = self { return true }
        return false
    }

    public var isLoaded: Bool { value != nil }

    /// Transforms the loaded value while preserving the surrounding state.
    public func map<T: Sendable>(_ transform: (Value) -> T) -> Loadable<T> {
        switch self {
        case .idle: .idle
        case .loading: .loading
        case let .loaded(value): .loaded(transform(value))
        case let .failed(error): .failed(error)
        }
    }
}
