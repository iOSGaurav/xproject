import Foundation

/// Where an endpoint's response body comes from.
public enum MockResponseSource: String, Sendable, Codable, CaseIterable, Identifiable {
    /// The body is edited and stored inline with the endpoint.
    case inline
    /// The body is read live from a JSON file on disk at request time.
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

/// A single mock endpoint: a method + path matched by the server, and the
/// response it returns.
public struct MockEndpoint: Identifiable, Sendable, Codable, Hashable {
    public let id: UUID
    public var name: String
    public var method: HTTPMethod
    public var path: String
    public var statusCode: Int
    public var contentType: String
    public var headers: [MockHeader]
    public var source: MockResponseSource
    public var inlineBody: String
    /// Absolute path to the JSON file used when `source == .file`.
    public var filePath: String
    public var delayMilliseconds: Int
    public var isEnabled: Bool

    public init(
        id: UUID = UUID(),
        name: String = "New Endpoint",
        method: HTTPMethod = .get,
        path: String = "/example",
        statusCode: Int = 200,
        contentType: String = "application/json",
        headers: [MockHeader] = [],
        source: MockResponseSource = .inline,
        inlineBody: String = "{\n  \"message\": \"Hello from DevKit mock server\"\n}",
        filePath: String = "",
        delayMilliseconds: Int = 0,
        isEnabled: Bool = true
    ) {
        self.id = id
        self.name = name
        self.method = method
        self.path = path
        self.statusCode = statusCode
        self.contentType = contentType
        self.headers = headers
        self.source = source
        self.inlineBody = inlineBody
        self.filePath = filePath
        self.delayMilliseconds = delayMilliseconds
        self.isEnabled = isEnabled
    }

    /// A stable label for lists and menus.
    public var displayTitle: String {
        "\(method.rawValue) \(path)"
    }
}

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

/// A logged incoming request, for the live request log.
public struct MockRequestLog: Identifiable, Sendable, Hashable {
    public let id: UUID
    public let method: String
    public let path: String
    public let matched: Bool
    public let statusCode: Int
    public let date: Date

    public init(method: String, path: String, matched: Bool, statusCode: Int, date: Date = Date()) {
        id = UUID()
        self.method = method
        self.path = path
        self.matched = matched
        self.statusCode = statusCode
        self.date = date
    }
}
