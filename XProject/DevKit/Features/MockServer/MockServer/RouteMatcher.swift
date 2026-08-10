import Foundation

/// A parsed HTTP request, broken into the parts the matcher and templating need.
public struct ParsedMockRequest: Sendable {
    public let method: String
    public let path: String
    public let query: [String: String]
    public let queryString: String
    public let headers: [String: String]
    public let body: String

    public init(
        method: String,
        path: String,
        query: [String: String],
        queryString: String,
        headers: [String: String],
        body: String
    ) {
        self.method = method
        self.path = path
        self.query = query
        self.queryString = queryString
        self.headers = headers
        self.body = body
    }
}

/// Parses raw request bytes and matches requests against endpoint patterns.
///
/// Path patterns support `:name` capture segments (e.g. `/users/:id`) and a
/// trailing `*` wildcard (e.g. `/files/*`). Captured segments are returned so
/// they can be interpolated into responses.
public enum RouteMatcher {
    public static func parse(_ data: Data) -> ParsedMockRequest {
        let text = String(decoding: data, as: UTF8.self)
        let sections = text.components(separatedBy: "\r\n\r\n")
        let head = sections.first ?? ""
        let body = sections.count > 1 ? sections.dropFirst().joined(separator: "\r\n\r\n") : ""

        let lines = head.components(separatedBy: "\r\n")
        let requestLine = lines.first ?? ""
        let parts = requestLine.split(separator: " ")
        let method = parts.count > 0 ? String(parts[0]) : ""
        let rawTarget = parts.count > 1 ? String(parts[1]) : "/"

        var path = rawTarget
        var queryString = ""
        if let separator = rawTarget.firstIndex(of: "?") {
            path = String(rawTarget[..<separator])
            queryString = String(rawTarget[rawTarget.index(after: separator)...])
        }

        var headers: [String: String] = [:]
        for line in lines.dropFirst() {
            guard let colon = line.firstIndex(of: ":") else { continue }
            let key = String(line[..<colon]).trimmingCharacters(in: .whitespaces)
            let value = String(line[line.index(after: colon)...]).trimmingCharacters(in: .whitespaces)
            if !key.isEmpty { headers[key] = value }
        }

        return ParsedMockRequest(
            method: method,
            path: path,
            query: parseQuery(queryString),
            queryString: queryString,
            headers: headers,
            body: body
        )
    }

    private static func parseQuery(_ queryString: String) -> [String: String] {
        guard !queryString.isEmpty else { return [:] }
        var result: [String: String] = [:]
        for pair in queryString.split(separator: "&") {
            let kv = pair.split(separator: "=", maxSplits: 1)
            let key = kv.first.map(String.init)?.removingPercentEncoding ?? String(kv.first ?? "")
            let value = kv.count > 1 ? (String(kv[1]).removingPercentEncoding ?? String(kv[1])) : ""
            if !key.isEmpty { result[key] = value }
        }
        return result
    }

    /// Matches a path pattern against a concrete path, returning captured
    /// parameters, or `nil` if it does not match.
    public static func matchPath(pattern: String, path: String) -> [String: String]? {
        let patternSegments = segments(pattern)
        let pathSegments = segments(path)

        var params: [String: String] = [:]
        var index = 0
        while index < patternSegments.count {
            let patternSegment = patternSegments[index]

            if patternSegment == "*" {
                return params // wildcard consumes the remainder
            }
            guard index < pathSegments.count else { return nil }
            let pathSegment = pathSegments[index]

            if patternSegment.hasPrefix(":") {
                params[String(patternSegment.dropFirst())] = pathSegment
            } else if patternSegment != pathSegment {
                return nil
            }
            index += 1
        }

        return patternSegments.count == pathSegments.count ? params : nil
    }

    /// Whether every match rule is satisfied by the request.
    public static func rulesSatisfied(_ rules: [MockMatchRule], request: ParsedMockRequest) -> Bool {
        for rule in rules where !rule.key.isEmpty {
            let actual: String? = switch rule.target {
            case .query: request.query[rule.key]
            case .header: request.headers.first { $0.key.caseInsensitiveCompare(rule.key) == .orderedSame }?.value
            }
            switch rule.op {
            case .exists:
                if actual == nil { return false }
            case .equals:
                if actual != rule.value { return false }
            case .contains:
                if actual?.contains(rule.value) != true { return false }
            }
        }
        return true
    }

    private static func segments(_ path: String) -> [String] {
        path.split(separator: "/").map(String.init)
    }
}
