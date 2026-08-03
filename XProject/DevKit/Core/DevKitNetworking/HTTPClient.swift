import Foundation

/// The abstraction every networking consumer depends on.
///
/// Depending on `any HTTPClient` rather than `URLSession` lets features be
/// tested against a scripted stub and lets cross-cutting behavior (auth, retry,
/// logging) be layered via ``RequestInterceptor`` without changing call sites.
public protocol HTTPClient: Sendable {
    /// Sends a request and returns the response, throwing ``NetworkError`` on
    /// transport or protocol failure.
    func send(_ request: HTTPRequest) async throws -> HTTPResponse
}

/// Mutates an outbound request before dispatch.
///
/// Interceptors compose: each is applied in order, enabling concerns such as
/// injecting an `Authorization` header or a correlation ID to be expressed once
/// and reused across every client.
public protocol RequestInterceptor: Sendable {
    func adapt(_ request: HTTPRequest) async throws -> HTTPRequest
}
