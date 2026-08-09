import Foundation

/// The platform a Firebase config file targets.
public enum FirebasePlatform: String, Sendable, Hashable {
    case apple
    case android

    public var title: String {
        switch self {
        case .apple: "Apple (GoogleService-Info.plist)"
        case .android: "Android (google-services.json)"
        }
    }

    public var systemImage: String {
        switch self {
        case .apple: "apple.logo"
        case .android: "candybarphone"
        }
    }
}

/// A single labeled configuration value.
public struct FirebaseConfigEntry: Identifiable, Sendable, Hashable {
    public let key: String
    public let label: String
    public let value: String
    /// Whether the value should be masked by default (e.g. an API key).
    public let isMaskable: Bool

    public var id: String { key }

    public init(key: String, label: String, value: String, isMaskable: Bool = false) {
        self.key = key
        self.label = label
        self.value = value
        self.isMaskable = isMaskable
    }
}

/// A parsed Firebase configuration file.
public struct FirebaseConfig: Sendable, Hashable {
    public let fileName: String
    public let platform: FirebasePlatform
    public let entries: [FirebaseConfigEntry]

    public init(fileName: String, platform: FirebasePlatform, entries: [FirebaseConfigEntry]) {
        self.fileName = fileName
        self.platform = platform
        self.entries = entries
    }
}
