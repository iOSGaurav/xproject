import Foundation

/// Errors surfaced by the networking layer.
public enum NetworkError: DevKitError {
    case invalidResponse
    case transportFailed(reason: String)
    case unacceptableStatus(code: Int)
    case decodingFailed(reason: String)

    public var code: String {
        switch self {
        case .invalidResponse: "network.response.invalid"
        case .transportFailed: "network.transport.failed"
        case .unacceptableStatus: "network.status.unacceptable"
        case .decodingFailed: "network.decoding.failed"
        }
    }

    public var message: String {
        switch self {
        case .invalidResponse:
            "The server returned a response that could not be understood."
        case .transportFailed:
            "The network request could not be completed."
        case let .unacceptableStatus(code):
            "The server responded with status \(code)."
        case .decodingFailed:
            "The response body could not be decoded."
        }
    }

    public var underlyingDescription: String? {
        switch self {
        case let .transportFailed(reason), let .decodingFailed(reason): reason
        case .invalidResponse, .unacceptableStatus: nil
        }
    }

    public var isRetryable: Bool {
        switch self {
        case .transportFailed: true
        case let .unacceptableStatus(code): code >= 500
        case .invalidResponse, .decodingFailed: false
        }
    }
}
