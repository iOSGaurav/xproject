import Foundation

/// Builds mock endpoints from an OpenAPI (v3) JSON document.
///
/// For each path + operation it creates an endpoint, converting OpenAPI
/// `{param}` segments to the matcher's `:param` form and using a 2xx response
/// example as the body when one is present.
public enum OpenAPIImporter {
    public enum ImportError: DevKitError {
        case unsupported
        public var code: String { "mock.openapi.unsupported" }
        public var message: String { "The file isn’t a recognizable OpenAPI document." }
    }

    public static func endpoints(from data: Data) throws -> [MockEndpoint] {
        guard let root = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              let paths = root["paths"] as? [String: Any]
        else {
            throw ImportError.unsupported
        }

        var endpoints: [MockEndpoint] = []
        for (rawPath, itemAny) in paths {
            guard let item = itemAny as? [String: Any] else { continue }
            let path = convertPath(rawPath)

            for (methodKey, operationAny) in item {
                guard let method = HTTPMethod(rawValue: methodKey.uppercased()),
                      let operation = operationAny as? [String: Any] else { continue }

                let (status, contentType, body) = exampleResponse(operation)
                let name = (operation["summary"] as? String)
                    ?? (operation["operationId"] as? String)
                    ?? "\(method.rawValue) \(path)"
                endpoints.append(MockEndpoint(
                    name: name,
                    method: method,
                    path: path,
                    responses: [MockResponse(statusCode: status, contentType: contentType, inlineBody: body)]
                ))
            }
        }

        guard !endpoints.isEmpty else { throw ImportError.unsupported }
        return endpoints.sorted { $0.path == $1.path ? $0.method.rawValue < $1.method.rawValue : $0.path < $1.path }
    }

    private static func convertPath(_ path: String) -> String {
        guard let regex = try? NSRegularExpression(pattern: "\\{([^}]+)\\}") else { return path }
        let range = NSRange(location: 0, length: (path as NSString).length)
        return regex.stringByReplacingMatches(in: path, range: range, withTemplate: ":$1")
    }

    private static func exampleResponse(_ operation: [String: Any]) -> (status: Int, contentType: String, body: String) {
        guard let responses = operation["responses"] as? [String: Any] else {
            return (200, "application/json", "{}")
        }

        let key = responses.keys.first { $0.hasPrefix("2") }
            ?? (responses.keys.contains("default") ? "default" : responses.keys.sorted().first)
        guard let key, let response = responses[key] as? [String: Any] else {
            return (200, "application/json", "{}")
        }

        let status = Int(key) ?? 200
        guard let content = response["content"] as? [String: Any],
              let (contentType, mediaAny) = content.first,
              let media = mediaAny as? [String: Any]
        else {
            return (status, "application/json", "{}")
        }

        if let example = media["example"] {
            return (status, contentType, prettyJSON(example))
        }
        if let examples = media["examples"] as? [String: Any],
           let first = examples.values.first as? [String: Any],
           let value = first["value"]
        {
            return (status, contentType, prettyJSON(value))
        }
        return (status, contentType, "{}")
    }

    private static func prettyJSON(_ object: Any) -> String {
        guard JSONSerialization.isValidJSONObject(object),
              let data = try? JSONSerialization.data(withJSONObject: object, options: [.prettyPrinted, .sortedKeys])
        else {
            return String(describing: object)
        }
        return String(decoding: data, as: UTF8.self)
    }
}
