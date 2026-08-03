import Foundation

/// The root error abstraction for the entire application.
///
/// Every domain error conforms to `DevKitError` so it can be uniformly logged,
/// surfaced to the user, and mapped to a recovery strategy. Conformers must be
/// `Sendable`; therefore they carry only `Sendable` context. When wrapping a
/// foreign, non-`Sendable` error, capture its description in
/// ``underlyingDescription`` rather than storing the error object itself.
public protocol DevKitError: Error, Sendable, CustomStringConvertible {
    /// Stable, machine-readable identifier, e.g. `"git.clone.authFailed"`.
    ///
    /// Codes are dot-namespaced by domain and never localized, making them safe
    /// to log, aggregate, and branch on.
    var code: String { get }

    /// Human-readable, user-facing description of what went wrong.
    var message: String { get }

    /// Description of an underlying cause, if this error wraps another.
    var underlyingDescription: String? { get }

    /// Whether retrying the identical operation might succeed.
    var isRetryable: Bool { get }
}

public extension DevKitError {
    var underlyingDescription: String? { nil }
    var isRetryable: Bool { false }

    var description: String {
        if let underlyingDescription {
            return "[\(code)] \(message) — caused by: \(underlyingDescription)"
        }
        return "[\(code)] \(message)"
    }
}

/// A general-purpose concrete error for cases that do not warrant a bespoke type.
///
/// Prefer a dedicated error enum inside a feature module; reach for
/// `GenericError` only at boundaries where richer typing adds no value.
public struct GenericError: DevKitError {
    public let code: String
    public let message: String
    public let underlyingDescription: String?
    public let isRetryable: Bool

    public init(
        code: String,
        message: String,
        underlyingDescription: String? = nil,
        isRetryable: Bool = false
    ) {
        self.code = code
        self.message = message
        self.underlyingDescription = underlyingDescription
        self.isRetryable = isRetryable
    }

    /// Wraps a foreign error, capturing its description in a `Sendable`-safe way.
    public init(code: String, wrapping error: any Error, isRetryable: Bool = false) {
        self.init(
            code: code,
            message: "An unexpected error occurred.",
            underlyingDescription: String(describing: error),
            isRetryable: isRetryable
        )
    }
}
