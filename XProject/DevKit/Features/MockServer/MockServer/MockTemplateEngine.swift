import Foundation

/// Renders `{{token}}` placeholders in a response body.
///
/// Supported tokens: `{{uuid}}`, `{{timestamp}}` (Unix seconds), `{{isoDate}}`,
/// `{{randomInt}}`, `{{random}}` (a random hex), and `{{params.NAME}}`,
/// `{{query.NAME}}`, `{{header.NAME}}` drawn from the request. Unknown tokens are
/// left untouched.
public enum MockTemplateEngine {
    public struct Context: Sendable {
        public var params: [String: String]
        public var query: [String: String]
        public var headers: [String: String]

        public init(params: [String: String] = [:], query: [String: String] = [:], headers: [String: String] = [:]) {
            self.params = params
            self.query = query
            self.headers = headers
        }
    }

    /// Whether a template contains any placeholder (cheap pre-check).
    public static func containsTokens(_ template: String) -> Bool {
        template.contains("{{")
    }

    public static func render(_ template: String, context: Context) -> String {
        guard containsTokens(template),
              let regex = try? NSRegularExpression(pattern: "\\{\\{\\s*([^}]+?)\\s*\\}\\}")
        else {
            return template
        }

        let text = template as NSString
        var result = ""
        var cursor = 0

        for match in regex.matches(in: template, range: NSRange(location: 0, length: text.length)) {
            result += text.substring(with: NSRange(location: cursor, length: match.range.location - cursor))
            let token = text.substring(with: match.range(at: 1))
            result += resolve(token, context: context) ?? text.substring(with: match.range)
            cursor = match.range.location + match.range.length
        }
        result += text.substring(from: cursor)
        return result
    }

    private static func resolve(_ token: String, context: Context) -> String? {
        switch token {
        case "uuid": return UUID().uuidString
        case "timestamp": return String(Int(Date().timeIntervalSince1970))
        case "isoDate": return ISO8601DateFormatter().string(from: Date())
        case "randomInt": return String(Int.random(in: 0 ... 9999))
        case "random": return String(format: "%08x", UInt32.random(in: .min ... .max))
        default:
            let parts = token.split(separator: ".", maxSplits: 1).map(String.init)
            guard parts.count == 2 else { return nil }
            let key = parts[1]
            switch parts[0] {
            case "params": return context.params[key]
            case "query": return context.query[key]
            case "header": return context.headers.first { $0.key.caseInsensitiveCompare(key) == .orderedSame }?.value
            default: return nil
            }
        }
    }
}
