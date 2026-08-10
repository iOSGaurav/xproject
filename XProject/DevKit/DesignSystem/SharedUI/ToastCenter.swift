import Observation
import SwiftUI

/// A transient, self-dismissing feedback message ("Copied", "Saved", …).
///
/// Distinct from the persistent in-app notification inbox: toasts are ephemeral
/// confirmations shown briefly and never stored.
@MainActor
@Observable
public final class ToastCenter {
    public enum Tint: Sendable {
        case info, success, warning, danger
    }

    public struct Toast: Identifiable, Sendable {
        public let id = UUID()
        public let message: String
        public let systemImage: String
        public let tint: Tint
    }

    public private(set) var toasts: [Toast] = []

    public nonisolated init() {}

    /// Shows a toast for a couple of seconds.
    public func show(_ message: String, systemImage: String = "checkmark.circle.fill", tint: Tint = .success) {
        let toast = Toast(message: message, systemImage: systemImage, tint: tint)
        toasts.append(toast)
        Task { [weak self] in
            try? await Task.sleep(nanoseconds: 2_200_000_000)
            self?.dismiss(toast.id)
        }
    }

    public func dismiss(_ id: Toast.ID) {
        toasts.removeAll { $0.id == id }
    }
}

public extension EnvironmentValues {
    /// The toast presenter. Read with `@Environment(\.toastCenter)`; the app shell
    /// injects the live instance, and unhosted contexts get a harmless default.
    @Entry var toastCenter = ToastCenter()
}

/// Renders active toasts stacked at the bottom of the window.
public struct ToastOverlay: View {
    private let center: ToastCenter

    public init(center: ToastCenter) {
        self.center = center
    }

    public var body: some View {
        VStack(spacing: Spacing.small) {
            ForEach(center.toasts) { toast in
                HStack(spacing: Spacing.small) {
                    Image(systemName: toast.systemImage).foregroundStyle(color(toast.tint))
                    Text(toast.message).font(Typography.callout)
                }
                .padding(.horizontal, Spacing.large)
                .padding(.vertical, Spacing.small)
                .background(.regularMaterial, in: Capsule())
                .overlay(Capsule().strokeBorder(Palette.separator, lineWidth: 1))
                .shadow(color: .black.opacity(0.2), radius: 12, y: 4)
                .transition(.move(edge: .bottom).combined(with: .opacity))
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottom)
        .padding(.bottom, Spacing.xxLarge)
        .animation(.spring(duration: 0.3), value: center.toasts.count)
        .allowsHitTesting(false)
    }

    private func color(_ tint: ToastCenter.Tint) -> Color {
        switch tint {
        case .info: Palette.info
        case .success: Palette.success
        case .warning: Palette.warning
        case .danger: Palette.danger
        }
    }
}
