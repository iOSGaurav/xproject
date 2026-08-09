import SwiftUI

/// A toolbar bell that shows the unread count and opens the notification inbox.
public struct NotificationBellButton: View {
    @Bindable private var store: NotificationCenterStore
    @State private var isPresented = false

    public init(store: NotificationCenterStore) {
        self.store = store
    }

    public var body: some View {
        Button {
            isPresented.toggle()
        } label: {
            Image(systemName: store.unreadCount > 0 ? "bell.badge" : "bell")
                .font(.title3)
                .symbolRenderingMode(.hierarchical)
                .overlay(alignment: .topTrailing) {
                    if store.unreadCount > 0 {
                        Text(store.unreadCount > 99 ? "99+" : "\(store.unreadCount)")
                            .font(.system(size: 9, weight: .bold))
                            .foregroundStyle(.white)
                            .padding(.horizontal, 4)
                            .padding(.vertical, 1)
                            .background(Palette.danger, in: Capsule())
                            .offset(x: 8, y: -6)
                    }
                }
        }
        .buttonStyle(.plain)
        .foregroundStyle(Palette.secondaryText)
        .help("Notifications")
        .accessibilityLabel(store.unreadCount > 0 ? "Notifications, \(store.unreadCount) unread" : "Notifications")
        .popover(isPresented: $isPresented, arrowEdge: .leading) {
            NotificationsPanelView(store: store)
                .frame(width: 360, height: 420)
        }
    }
}

/// The notification inbox: a header of bulk actions above the list of entries.
struct NotificationsPanelView: View {
    @Bindable var store: NotificationCenterStore

    var body: some View {
        VStack(spacing: 0) {
            header
            Divider()
            content
        }
    }

    private var header: some View {
        HStack {
            Text("Notifications")
                .font(Typography.headline)
            Spacer()
            if store.hasNotifications {
                Button("Mark All Read", action: store.markAllRead)
                    .buttonStyle(.borderless)
                    .disabled(store.unreadCount == 0)
                Button("Clear", role: .destructive, action: store.clearAll)
                    .buttonStyle(.borderless)
            }
        }
        .padding(Spacing.medium)
    }

    @ViewBuilder
    private var content: some View {
        if store.hasNotifications {
            ScrollView {
                LazyVStack(spacing: 0) {
                    ForEach(store.notifications) { notification in
                        NotificationRow(notification: notification) {
                            store.markRead(id: notification.id)
                        } onRemove: {
                            store.remove(id: notification.id)
                        }
                        Divider()
                    }
                }
            }
        } else {
            EmptyStateView(
                title: "No Notifications",
                systemImage: "bell.slash",
                message: "Activity and alerts from DevKit will appear here."
            )
            .frame(maxHeight: .infinity)
        }
    }
}

/// A single notification row with level icon, metadata, and a remove control.
private struct NotificationRow: View {
    let notification: DevKitNotification
    let onMarkRead: () -> Void
    let onRemove: () -> Void

    var body: some View {
        HStack(alignment: .top, spacing: Spacing.small) {
            Image(systemName: notification.level.systemImage)
                .foregroundStyle(tint)
                .font(.body)
                .padding(.top, 2)

            VStack(alignment: .leading, spacing: Spacing.xxSmall) {
                HStack(spacing: Spacing.xSmall) {
                    Text(notification.title)
                        .font(Typography.body.weight(.medium))
                    if !notification.isRead {
                        Circle().fill(Palette.accent).frame(width: 6, height: 6)
                    }
                }
                Text(notification.message)
                    .font(Typography.footnote)
                    .foregroundStyle(Palette.secondaryText)
                    .fixedSize(horizontal: false, vertical: true)
                HStack(spacing: Spacing.xSmall) {
                    Text(notification.source)
                    Text("·")
                    Text(notification.createdAt, format: .relative(presentation: .named))
                }
                .font(Typography.caption)
                .foregroundStyle(Palette.tertiaryText)
            }

            Spacer(minLength: 0)

            Button(action: onRemove) {
                Image(systemName: "xmark")
                    .font(.caption)
            }
            .buttonStyle(.borderless)
            .foregroundStyle(Palette.tertiaryText)
            .help("Dismiss")
        }
        .padding(Spacing.medium)
        .background(notification.isRead ? Color.clear : Palette.selection.opacity(0.5))
        .contentShape(Rectangle())
        .onTapGesture(perform: onMarkRead)
    }

    private var tint: Color {
        switch notification.level {
        case .info: Palette.info
        case .success: Palette.success
        case .warning: Palette.warning
        case .error: Palette.danger
        }
    }
}

@MainActor
private func makeNotificationPreviewStore() -> NotificationCenterStore {
    let store = NotificationCenterStore()
    store.post(title: "Plugins Ready", message: "3 plugins loaded successfully.", level: .success, source: "Plugins")
    store.post(
        title: "Storage Unavailable",
        message: "The on-disk store could not be opened; changes will not be saved.",
        level: .warning,
        source: "Storage"
    )
    return store
}

#Preview {
    NotificationsPanelView(store: makeNotificationPreviewStore())
        .frame(width: 360, height: 420)
}
