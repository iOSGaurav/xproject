import Foundation

/// Where a response body comes from.
public enum MockResponseSource: String, Sendable, Codable, CaseIterable, Identifiable {
    /// Edited and stored inline with the response.
    case inline
    /// Read live from a JSON file on disk at request time.
    case file

    public var id: String { rawValue }
    public var title: String {
        switch self {
        case .inline: "Inline"
        case .file: "JSON File"
        }
    }
}

/// A custom response header.
public struct MockHeader: Identifiable, Sendable, Codable, Hashable {
    public let id: UUID
    public var key: String
    public var value: String

    public init(id: UUID = UUID(), key: String = "", value: String = "") {
        self.id = id
        self.key = key
        self.value = value
    }
}

// MARK: - Matching

/// What part of the request a match rule inspects.
public enum MockMatchTarget: String, Sendable, Codable, CaseIterable, Identifiable {
    case query
    case header
    public var id: String { rawValue }
    public var title: String { rawValue.capitalized }
}

/// How a match rule compares.
public enum MockMatchOperator: String, Sendable, Codable, CaseIterable, Identifiable {
    case equals
    case contains
    case exists
    public var id: String { rawValue }
    public var title: String { rawValue.capitalized }
}

/// An additional condition (beyond method + path) an endpoint requires to match.
public struct MockMatchRule: Identifiable, Sendable, Codable, Hashable {
    public let id: UUID
    public var target: MockMatchTarget
    public var key: String
    public var value: String
    public var op: MockMatchOperator

    public init(
        id: UUID = UUID(),
        target: MockMatchTarget = .query,
        key: String = "",
        value: String = "",
        op: MockMatchOperator = .equals
    ) {
        self.id = id
        self.target = target
        self.key = key
        self.value = value
        self.op = op
    }
}

// MARK: - Response

/// One possible response an endpoint can return.
public struct MockResponse: Identifiable, Sendable, Codable, Hashable {
    public let id: UUID
    public var name: String
    public var statusCode: Int
    public var contentType: String
    public var headers: [MockHeader]
    public var source: MockResponseSource
    public var inlineBody: String
    public var filePath: String
    /// Relative weight when the endpoint uses the weighted strategy.
    public var weight: Int

    public init(
        id: UUID = UUID(),
        name: String = "Default",
        statusCode: Int = 200,
        contentType: String = "application/json",
        headers: [MockHeader] = [],
        source: MockResponseSource = .inline,
        inlineBody: String = "{\n  \"message\": \"Hello from DevKit mock server\"\n}",
        filePath: String = "",
        weight: Int = 1
    ) {
        self.id = id
        self.name = name
        self.statusCode = statusCode
        self.contentType = contentType
        self.headers = headers
        self.source = source
        self.inlineBody = inlineBody
        self.filePath = filePath
        self.weight = weight
    }
}

/// How an endpoint chooses among its responses when it has more than one.
public enum MockResponseStrategy: String, Sendable, Codable, CaseIterable, Identifiable {
    /// Always return the first response.
    case first
    /// Cycle through responses in order, one per request.
    case sequential
    /// Pick randomly, respecting each response's weight.
    case weighted
    /// Pick uniformly at random.
    case random

    public var id: String { rawValue }
    public var title: String {
        switch self {
        case .first: "First"
        case .sequential: "Sequential"
        case .weighted: "Weighted"
        case .random: "Random"
        }
    }
}

// MARK: - Endpoint

/// A mock endpoint: how requests are matched and what responses they receive.
public struct MockEndpoint: Identifiable, Sendable, Codable, Hashable {
    public let id: UUID
    public var name: String
    public var method: HTTPMethod
    /// Path pattern; supports `:param` segments and a trailing `*` wildcard.
    public var path: String
    public var matchRules: [MockMatchRule]
    public var responses: [MockResponse]
    public var strategy: MockResponseStrategy
    public var delayMilliseconds: Int
    public var isEnabled: Bool

    public init(
        id: UUID = UUID(),
        name: String = "New Endpoint",
        method: HTTPMethod = .get,
        path: String = "/example",
        matchRules: [MockMatchRule] = [],
        responses: [MockResponse] = [MockResponse()],
        strategy: MockResponseStrategy = .first,
        delayMilliseconds: Int = 0,
        isEnabled: Bool = true
    ) {
        self.id = id
        self.name = name
        self.method = method
        self.path = path
        self.matchRules = matchRules
        self.responses = responses.isEmpty ? [MockResponse()] : responses
        self.strategy = strategy
        self.delayMilliseconds = delayMilliseconds
        self.isEnabled = isEnabled
    }

    public var displayTitle: String { "\(method.rawValue) \(path)" }

    /// Whether the path pattern contains parameters or a wildcard.
    public var isDynamicPath: Bool {
        path.contains(":") || path.contains("*")
    }
}

// MARK: - Proxy

/// Forwarding configuration for requests that match no endpoint.
public struct MockProxyConfig: Sendable, Codable, Hashable {
    public var isEnabled: Bool
    public var upstreamBaseURL: String
    /// When true, a forwarded response is saved as a new endpoint.
    public var recordResponses: Bool

    public init(isEnabled: Bool = false, upstreamBaseURL: String = "", recordResponses: Bool = false) {
        self.isEnabled = isEnabled
        self.upstreamBaseURL = upstreamBaseURL
        self.recordResponses = recordResponses
    }
}

/// The full persisted mock configuration.
public struct MockServerConfig: Sendable, Codable, Hashable {
    public var endpoints: [MockEndpoint]
    public var proxy: MockProxyConfig

    public init(endpoints: [MockEndpoint] = [], proxy: MockProxyConfig = MockProxyConfig()) {
        self.endpoints = endpoints
        self.proxy = proxy
    }
}

// MARK: - Runtime

/// The runtime status of the mock server.
public enum MockServerStatus: Sendable, Equatable {
    case stopped
    case starting
    case running(port: UInt16)
    case failed(reason: String)

    public var isRunning: Bool {
        if case .running = self { return true }
        return false
    }
}

/// How a request was resolved, for the log.
public enum MockRequestOutcome: String, Sendable, Hashable {
    case matched
    case proxied
    case unmatched
}

/// A logged incoming request with enough detail to inspect it.
public struct MockRequestLog: Identifiable, Sendable, Hashable {
    public let id: UUID
    public let method: String
    public let path: String
    public let query: String
    public let outcome: MockRequestOutcome
    public let statusCode: Int
    public let date: Date
    public let requestHeaders: [String: String]
    public let requestBody: String
    public let responseBody: String

    public init(
        method: String,
        path: String,
        query: String,
        outcome: MockRequestOutcome,
        statusCode: Int,
        date: Date = Date(),
        requestHeaders: [String: String] = [:],
        requestBody: String = "",
        responseBody: String = ""
    ) {
        id = UUID()
        self.method = method
        self.path = path
        self.query = query
        self.outcome = outcome
        self.statusCode = statusCode
        self.date = date
        self.requestHeaders = requestHeaders
        self.requestBody = requestBody
        self.responseBody = responseBody
    }
}
