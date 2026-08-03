import Foundation
import UserNotifications

/// Delivers user notifications on a plugin's behalf.
///
/// Best-effort: if notification authorization is unavailable or denied, the
/// call quietly no-ops rather than propagating an error, since a missing
/// notification should never fail the plugin operation that requested it.
enum NotificationPoster {
    static func post(title: String, body: String) async {
        let center = UNUserNotificationCenter.current()

        let settings = await center.notificationSettings()
        if settings.authorizationStatus == .notDetermined {
            _ = try? await center.requestAuthorization(options: [.alert, .sound])
        }

        let content = UNMutableNotificationContent()
        content.title = title
        content.body = body

        let request = UNNotificationRequest(
            identifier: UUID().uuidString,
            content: content,
            trigger: nil
        )
        try? await center.add(request)
    }
}
