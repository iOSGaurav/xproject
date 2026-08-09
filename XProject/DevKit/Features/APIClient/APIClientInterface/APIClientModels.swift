import Foundation

/// A toggleable key/value pair used for headers and query parameters.
public struct KeyValueItem: Identifiable, Sendable, Hashable {
    public let id: UUID
    public var key: String
    public var value: String
    public var isEnabled: Bool

    public init(id: UUID = UUID(), key: String = "", value: String = "", isEnabled: Bool = true) {
        self.id = id
        self.key = key
        self.value = value
        self.isEnabled = isEnabled
    }
}

/// A named environment variable substituted into requests via `{{name}}`.
public struct APIVariable: Identifiable, Sendable, Hashable {
    public let id: UUID
    public var key: String
    public var value: String

    public init(id: UUID = UUID(), key: String = "", value: String = "") {
        self.id = id
        self.key = key
        self.value = value
    }
}

/// The kind of request body to send.
public enum HTTPBodyKind: String, Sendable, CaseIterable, Identifiable {
    case none
    case json
    case text

    public var id: String { rawValue }
    public var title: String {
        switch self {
        case .none: "None"
        case .json: "JSON"
        case .text: "Text"
        }
    }
}

/// A response header, in a form convenient for list rendering.
public struct APIHeader: Identifiable, Sendable, Hashable {
    public let name: String
    public let value: String
    public var id: String { name }

    public init(name: String, value: String) {
        self.name = name
        self.value = value
    }
}

/// A completed HTTP response, prepared for display.
public struct APIResponse: Sendable {
    public let statusCode: Int
    public let statusText: String
    public let durationMilliseconds: Double
    public let sizeBytes: Int
    public let headers: [APIHeader]
    public let rawBody: String
    public let prettyBody: String
    public let isJSON: Bool

    public var isSuccess: Bool { (200 ..< 300).contains(statusCode) }

    public init(from response: HTTPResponse, durationMilliseconds: Double) {
        statusCode = response.statusCode
        statusText = HTTPURLResponse.localizedString(forStatusCode: response.statusCode).capitalized
        self.durationMilliseconds = durationMilliseconds
        sizeBytes = response.body.count
        headers = response.headers
            .map { APIHeader(name: $0.key, value: $0.value) }
            .sorted { $0.name.localizedCaseInsensitiveCompare($1.name) == .orderedAscending }

        let raw = response.bodyString ?? "<\(response.body.count) bytes of binary data>"
        rawBody = raw

        if let object = try? JSONSerialization.jsonObject(with: response.body),
           let pretty = try? JSONSerialization.data(
               withJSONObject: object,
               options: [.prettyPrinted, .sortedKeys, .withoutEscapingSlashes]
           ),
           let string = String(data: pretty, encoding: .utf8)
        {
            prettyBody = string
            isJSON = true
        } else {
            prettyBody = raw
            isJSON = false
        }
    }
}

/// A record of a sent request for the history list.
public struct APIHistoryEntry: Identifiable, Sendable, Hashable {
    public let id: UUID
    public let method: HTTPMethod
    public let url: String
    public let statusCode: Int
    public let date: Date

    public init(method: HTTPMethod, url: String, statusCode: Int, date: Date = Date()) {
        id = UUID()
        self.method = method
        self.url = url
        self.statusCode = statusCode
        self.date = date
    }
}
