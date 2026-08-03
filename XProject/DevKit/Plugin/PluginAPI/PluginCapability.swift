import Foundation

/// A discrete permission a plugin may request.
///
/// Capabilities are the unit of the plugin security model: a plugin declares
/// the capabilities it needs in its manifest, the user grants them, and the
/// host enforces every access at the point of use. Keep the set small and
/// meaningful — each capability is a distinct trust decision for the user.
public enum PluginCapability: String, Sendable, Hashable, Codable, CaseIterable, Identifiable {
    case fileSystemRead
    case fileSystemWrite
    case network
    case shell
    case git
    case clipboard
    case notifications
    case persistentStorage
    case aiProviders
    case commands
    case userInterface

    public var id: String { rawValue }

    /// A short, user-facing name for permission prompts.
    public var displayName: String {
        switch self {
        case .fileSystemRead: "Read Files"
        case .fileSystemWrite: "Write Files"
        case .network: "Network Access"
        case .shell: "Run Commands"
        case .git: "Git Access"
        case .clipboard: "Clipboard"
        case .notifications: "Notifications"
        case .persistentStorage: "Persistent Storage"
        case .aiProviders: "AI Providers"
        case .commands: "Contribute Commands"
        case .userInterface: "Contribute UI"
        }
    }

    /// How risky granting the capability is, used to order and emphasize
    /// prompts. Higher demands more scrutiny.
    public var risk: Risk {
        switch self {
        case .shell, .fileSystemWrite: .high
        case .fileSystemRead, .network, .git, .aiProviders: .medium
        case .clipboard, .notifications, .persistentStorage, .commands, .userInterface: .low
        }
    }

    public enum Risk: Int, Sendable, Comparable {
        case low, medium, high
        public static func < (lhs: Risk, rhs: Risk) -> Bool { lhs.rawValue < rhs.rawValue }
    }
}
