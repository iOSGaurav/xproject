import Foundation

/// The HTTP verbs the client supports.
public enum HTTPMethod: String, Sendable, Hashable, Codable, CaseIterable {
    case get = "GET"
    case post = "POST"
    case put = "PUT"
    case patch = "PATCH"
    case delete = "DELETE"
    case head = "HEAD"
    case options = "OPTIONS"
}

/// A value-typed, `Sendable` description of an outbound HTTP request.
///
/// Modeling the request as a plain value keeps it easy to construct, inspect,
/// mutate through interceptors, and log — without touching `URLRequest` until
/// the moment of dispatch.
public struct HTTPRequest: Sendable, Hashable {
    public var url: URL
    public var method: HTTPMethod
    public var headers: [String: String]
    public var body: Data?
    public var timeout: TimeInterval

    public init(
        url: URL,
        method: HTTPMethod = .get,
        headers: [String: String] = [:],
        body: Data? = nil,
        timeout: TimeInterval = 60
    ) {
        self.url = url
        self.method = method
        self.headers = headers
        self.body = body
        self.timeout = timeout
    }

    /// Returns a copy with an additional or replaced header.
    public func settingHeader(_ name: String, to value: String) -> HTTPRequest {
        var copy = self
        copy.headers[name] = value
        return copy
    }

    /// Bridges to a `URLRequest` for dispatch.
    public func urlRequest() -> URLRequest {
        var request = URLRequest(url: url, timeoutInterval: timeout)
        request.httpMethod = method.rawValue
        request.httpBody = body
        for (name, value) in headers {
            request.setValue(value, forHTTPHeaderField: name)
        }
        return request
    }
}
