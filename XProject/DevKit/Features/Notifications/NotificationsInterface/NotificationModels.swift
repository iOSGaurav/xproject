import Foundation

/// The severity of an in-app notification, driving its icon and tint.
public enum NotificationLevel: String, Sendable, Codable, CaseIterable, Hashable {
    case info
    case success
    case warning
    case error

    public var systemImage: String {
        switch self {
        case .info: "info.circle.fill"
        case .success: "checkmark.circle.fill"
        case .warning: "exclamationmark.triangle.fill"
        case .error: "xmark.octagon.fill"
        }
    }
}

/// An entry in the app's in-app notification inbox.
///
/// A pure value type posted by app code and features (e.g. a completed export or
/// a storage warning). Distinct from OS `UNUserNotification`s, which plugins
/// deliver separately.
public struct DevKitNotification: Identifiable, Sendable, Hashable {
    public let id: Identifier<DevKitNotification>
    public var title: String
    public var message: String
    public var level: NotificationLevel
    /// A short label for the origin, e.g. "Plugins" or "Git".
    public var source: String
    public var createdAt: Date
    public var isRead: Bool

    public init(
        id: Identifier<DevKitNotification> = .generate(),
        title: String,
        message: String,
        level: NotificationLevel = .info,
        source: String,
        createdAt: Date = Date(),
        isRead: Bool = false
    ) {
        self.id = id
        self.title = title
        self.message = message
        self.level = level
        self.source = source
        self.createdAt = createdAt
        self.isRead = isRead
    }
}
