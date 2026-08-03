import SwiftUI

/// A ``Badge`` specialized for ``HealthStatus``, mapping each status to a
/// consistent color and SF Symbol across every dashboard in the app.
public struct StatusBadge: View {
    private let status: HealthStatus

    public init(_ status: HealthStatus) {
        self.status = status
    }

    public var body: some View {
        Badge(
            status.rawValue.capitalized,
            systemImage: status.systemImage,
            tint: tint
        )
        .accessibilityLabel("Status: \(status.rawValue)")
    }

    private var tint: Color {
        switch status {
        case .healthy: Palette.success
        case .warning: Palette.warning
        case .critical: Palette.danger
        case .unknown: Palette.neutral
        }
    }
}

#Preview {
    VStack(alignment: .leading) {
        ForEach(HealthStatus.allCases, id: \.self) { status in
            StatusBadge(status)
        }
    }
    .padding()
}
