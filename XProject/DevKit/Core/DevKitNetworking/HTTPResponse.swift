import Foundation

/// A value-typed HTTP response with typed-decoding conveniences.
public struct HTTPResponse: Sendable {
    public let statusCode: Int
    public let headers: [String: String]
    public let body: Data

    public init(statusCode: Int, headers: [String: String], body: Data) {
        self.statusCode = statusCode
        self.headers = headers
        self.body = body
    }

    /// Whether the status code is in the 2xx range.
    public var isSuccess: Bool {
        (200..<300).contains(statusCode)
    }

    /// Decodes the body as JSON into `type`.
    public func decode<T: Decodable>(
        _ type: T.Type = T.self,
        using decoder: JSONDecoder = JSONDecoder()
    ) throws -> T {
        do {
            return try decoder.decode(T.self, from: body)
        } catch {
            throw NetworkError.decodingFailed(reason: String(describing: error))
        }
    }

    /// The body decoded as a UTF-8 string, if representable.
    public var bodyString: String? {
        String(data: body, encoding: .utf8)
    }
}
