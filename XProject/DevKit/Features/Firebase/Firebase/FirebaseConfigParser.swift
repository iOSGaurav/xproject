import Foundation

/// Parses Firebase configuration files into a uniform ``FirebaseConfig``.
///
/// Supports Apple's `GoogleService-Info.plist` and Android's
/// `google-services.json`. This is a static inspector — it reads and presents
/// the config; it does not initialize any Firebase SDK.
public enum FirebaseConfigParser {
    public enum ParseError: DevKitError {
        case unsupportedFile
        case invalidContents

        public var code: String {
            switch self {
            case .unsupportedFile: "firebase.config.unsupported"
            case .invalidContents: "firebase.config.invalid"
            }
        }

        public var message: String {
            switch self {
            case .unsupportedFile: "Choose a GoogleService-Info.plist or google-services.json file."
            case .invalidContents: "The file could not be parsed as a Firebase configuration."
            }
        }
    }

    public static func parse(url: URL) throws -> FirebaseConfig {
        let data = try Data(contentsOf: url)
        switch url.pathExtension.lowercased() {
        case "plist": return try parsePlist(data, fileName: url.lastPathComponent)
        case "json": return try parseJSON(data, fileName: url.lastPathComponent)
        default: throw ParseError.unsupportedFile
        }
    }

    // MARK: Apple plist

    private static let appleLabels: [(key: String, label: String, maskable: Bool)] = [
        ("PROJECT_ID", "Project ID", false),
        ("GOOGLE_APP_ID", "App ID", false),
        ("BUNDLE_ID", "Bundle ID", false),
        ("GCM_SENDER_ID", "Sender ID", false),
        ("STORAGE_BUCKET", "Storage Bucket", false),
        ("DATABASE_URL", "Database URL", false),
        ("API_KEY", "API Key", true),
        ("CLIENT_ID", "Client ID", false),
        ("REVERSED_CLIENT_ID", "Reversed Client ID", false),
    ]

    private static func parsePlist(_ data: Data, fileName: String) throws -> FirebaseConfig {
        guard let dictionary = try? PropertyListSerialization.propertyList(from: data, format: nil) as? [String: Any] else {
            throw ParseError.invalidContents
        }

        var entries: [FirebaseConfigEntry] = []
        var consumed = Set<String>()

        for descriptor in appleLabels {
            guard let raw = dictionary[descriptor.key] else { continue }
            consumed.insert(descriptor.key)
            entries.append(FirebaseConfigEntry(
                key: descriptor.key,
                label: descriptor.label,
                value: stringValue(raw),
                isMaskable: descriptor.maskable
            ))
        }

        // Surface any remaining keys so nothing is hidden.
        for (key, raw) in dictionary.sorted(by: { $0.key < $1.key }) where !consumed.contains(key) {
            entries.append(FirebaseConfigEntry(key: key, label: humanize(key), value: stringValue(raw)))
        }

        guard !entries.isEmpty else { throw ParseError.invalidContents }
        return FirebaseConfig(fileName: fileName, platform: .apple, entries: entries)
    }

    // MARK: Android JSON

    private static func parseJSON(_ data: Data, fileName: String) throws -> FirebaseConfig {
        guard let root = try? JSONSerialization.jsonObject(with: data) as? [String: Any] else {
            throw ParseError.invalidContents
        }

        let projectInfo = root["project_info"] as? [String: Any]
        let firstClient = (root["client"] as? [[String: Any]])?.first
        let clientInfo = firstClient?["client_info"] as? [String: Any]
        let androidInfo = clientInfo?["android_client_info"] as? [String: Any]
        let apiKey = (firstClient?["api_key"] as? [[String: Any]])?.first?["current_key"]

        let candidates: [(key: String, label: String, value: Any?, maskable: Bool)] = [
            ("project_id", "Project ID", projectInfo?["project_id"], false),
            ("project_number", "Project Number", projectInfo?["project_number"], false),
            ("storage_bucket", "Storage Bucket", projectInfo?["storage_bucket"], false),
            ("mobile_sdk_app_id", "App ID", clientInfo?["mobile_sdk_app_id"], false),
            ("package_name", "Package Name", androidInfo?["package_name"], false),
            ("current_key", "API Key", apiKey, true),
        ]

        let entries = candidates.compactMap { candidate -> FirebaseConfigEntry? in
            guard let value = candidate.value else { return nil }
            return FirebaseConfigEntry(
                key: candidate.key,
                label: candidate.label,
                value: stringValue(value),
                isMaskable: candidate.maskable
            )
        }

        guard !entries.isEmpty else { throw ParseError.invalidContents }
        return FirebaseConfig(fileName: fileName, platform: .android, entries: entries)
    }

    // MARK: Helpers

    private static func stringValue(_ raw: Any) -> String {
        switch raw {
        case let bool as Bool: bool ? "true" : "false"
        case let string as String: string
        case let number as NSNumber: number.stringValue
        default: String(describing: raw)
        }
    }

    private static func humanize(_ key: String) -> String {
        key.replacingOccurrences(of: "_", with: " ").capitalized
    }
}
