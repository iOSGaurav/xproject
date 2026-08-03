import Foundation

/// Identifies a single injectable dependency and supplies its default values.
///
/// Conform a private key type per dependency, then expose it through a computed
/// property on ``DependencyValues``:
///
/// ```swift
/// private enum HTTPClientKey: DependencyKey {
///     static let liveValue: any HTTPClient = URLSessionHTTPClient()
/// }
/// public extension DependencyValues {
///     var httpClient: any HTTPClient {
///         get { self[HTTPClientKey.self] }
///         set { self[HTTPClientKey.self] = newValue }
///     }
/// }
/// ```
public protocol DependencyKey {
    /// The type of value this key resolves to. Must be `Sendable` so
    /// dependencies can cross isolation boundaries freely.
    associatedtype Value: Sendable

    /// The implementation used when the app runs for real.
    static var liveValue: Value { get }

    /// The implementation used under test. Defaults to ``liveValue`` unless a
    /// key opts into a distinct, hermetic test double.
    static var testValue: Value { get }
}

public extension DependencyKey {
    static var testValue: Value { liveValue }
}
