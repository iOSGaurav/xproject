import Foundation
import Observation

/// The app-wide, in-memory notification inbox.
///
/// Owned by the composition root so any feature can post to a single, shared
/// inbox surfaced in the toolbar. History is capped so a long-running session
/// cannot grow unbounded.
@MainActor
@Observable
public final class NotificationCenterStore {
    public private(set) var notifications: [DevKitNotification] = []

    private let logger = DevKitLogger(category: .app)

    /// The most notifications retained; older ones are dropped.
    private static let historyLimit = 100

    public init() {}

    public var unreadCount: Int {
        notifications.reduce(0) { $0 + ($1.isRead ? 0 : 1) }
    }

    public var hasNotifications: Bool { !notifications.isEmpty }

    // MARK: Posting

    /// Posts a notification, returning the stored value.
    @discardableResult
    public func post(
        title: String,
        message: String,
        level: NotificationLevel = .info,
        source: String
    ) -> DevKitNotification {
        let notification = DevKitNotification(
            title: title,
            message: message,
            level: level,
            source: source
        )
        post(notification)
        return notification
    }

    public func post(_ notification: DevKitNotification) {
        notifications.insert(notification, at: 0)
        if notifications.count > Self.historyLimit {
            notifications.removeLast(notifications.count - Self.historyLimit)
        }
        logger.info("Notification [\(notification.level.rawValue)] \(notification.source): \(notification.title)")
    }

    // MARK: Mutations

    public func markRead(id: DevKitNotification.ID) {
        guard let index = notifications.firstIndex(where: { $0.id == id }) else { return }
        notifications[index].isRead = true
    }

    public func markAllRead() {
        for index in notifications.indices where !notifications[index].isRead {
            notifications[index].isRead = true
        }
    }

    public func remove(id: DevKitNotification.ID) {
        notifications.removeAll { $0.id == id }
    }

    public func clearAll() {
        notifications.removeAll()
    }
}
