import Foundation

/// The production ``HTTPClient``, backed by `URLSession`.
///
/// Actor isolation serializes access to its interceptor chain and centralizes
/// request/response logging. Interceptors run in declaration order before each
/// request is dispatched.
public actor URLSessionHTTPClient: HTTPClient {
    private let session: URLSession
    private let interceptors: [any RequestInterceptor]
    private let logger = DevKitLogger(category: .network)

    public init(
        session: URLSession = .shared,
        interceptors: [any RequestInterceptor] = []
    ) {
        self.session = session
        self.interceptors = interceptors
    }

    public func send(_ request: HTTPRequest) async throws -> HTTPResponse {
        var adapted = request
        for interceptor in interceptors {
            adapted = try await interceptor.adapt(adapted)
        }

        logger.debug("→ \(adapted.method.rawValue) \(adapted.url.absoluteString)")

        let data: Data
        let response: URLResponse
        do {
            (data, response) = try await session.data(for: adapted.urlRequest())
        } catch {
            logger.error("✕ \(adapted.url.absoluteString): \(String(describing: error))")
            throw NetworkError.transportFailed(reason: String(describing: error))
        }

        guard let http = response as? HTTPURLResponse else {
            throw NetworkError.invalidResponse
        }

        var headers: [String: String] = [:]
        for (key, value) in http.allHeaderFields {
            if let name = key as? String {
                headers[name] = String(describing: value)
            }
        }

        logger.debug("← \(http.statusCode) \(adapted.url.absoluteString)")

        return HTTPResponse(
            statusCode: http.statusCode,
            headers: headers,
            body: data
        )
    }
}
