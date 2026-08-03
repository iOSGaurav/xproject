import Foundation

private enum HTTPClientKey: DependencyKey {
    static let liveValue: any HTTPClient = URLSessionHTTPClient()
}

public extension DependencyValues {
    /// The ambient HTTP client. Features resolve this rather than constructing
    /// their own `URLSession`, so behavior and test doubles are consistent.
    var httpClient: any HTTPClient {
        get { self[HTTPClientKey.self] }
        set { self[HTTPClientKey.self] = newValue }
    }
}
