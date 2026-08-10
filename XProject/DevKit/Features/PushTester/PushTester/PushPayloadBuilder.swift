import Foundation

/// Builds the JSON payload sent to APNs / `simctl push` from a ``PushPayload``.
public enum PushPayloadBuilder {
    public enum BuildError: DevKitError {
        case invalidCustomJSON

        public var code: String { "push.payload.invalidCustomJSON" }
        public var message: String { "The custom JSON is not a valid JSON object." }
    }

    /// The `apns-push-type` header value implied by the payload.
    public static func pushType(for payload: PushPayload) -> String {
        let hasAlert = !payload.title.isEmpty || !payload.body.isEmpty || !payload.subtitle.isEmpty
        return payload.contentAvailable && !hasAlert ? "background" : "alert"
    }

    public static func dictionary(from payload: PushPayload) throws -> [String: Any] {
        var alert: [String: Any] = [:]
        if !payload.title.isEmpty { alert["title"] = payload.title }
        if !payload.subtitle.isEmpty { alert["subtitle"] = payload.subtitle }
        if !payload.body.isEmpty { alert["body"] = payload.body }

        var aps: [String: Any] = [:]
        if !alert.isEmpty { aps["alert"] = alert }
        if let badge = Int(payload.badge.trimmingCharacters(in: .whitespaces)) { aps["badge"] = badge }
        if !payload.sound.isEmpty { aps["sound"] = payload.sound }
        if !payload.category.isEmpty { aps["category"] = payload.category }
        if !payload.threadID.isEmpty { aps["thread-id"] = payload.threadID }
        if payload.mutableContent { aps["mutable-content"] = 1 }
        if payload.contentAvailable { aps["content-available"] = 1 }
        if let level = payload.interruptionLevel { aps["interruption-level"] = level.rawValue }

        var root: [String: Any] = ["aps": aps]
        if !payload.attachmentURL.isEmpty { root["attachment-url"] = payload.attachmentURL }

        let trimmedCustom = payload.customJSON.trimmingCharacters(in: .whitespacesAndNewlines)
        if !trimmedCustom.isEmpty {
            guard let data = trimmedCustom.data(using: .utf8),
                  let custom = try? JSONSerialization.jsonObject(with: data) as? [String: Any]
            else {
                throw BuildError.invalidCustomJSON
            }
            for (key, value) in custom {
                root[key] = value
            }
        }

        return root
    }

    public static func data(from payload: PushPayload, prettyPrinted: Bool = false) throws -> Data {
        let options: JSONSerialization.WritingOptions = prettyPrinted ? [.prettyPrinted, .sortedKeys] : []
        return try JSONSerialization.data(withJSONObject: dictionary(from: payload), options: options)
    }

    /// A pretty-printed preview of the payload, or the error text if it can't be
    /// built.
    public static func previewString(for payload: PushPayload) -> String {
        do {
            let data = try data(from: payload, prettyPrinted: true)
            return String(decoding: data, as: UTF8.self)
        } catch {
            return "// \((error as? any DevKitError)?.message ?? "Invalid payload")"
        }
    }
}
