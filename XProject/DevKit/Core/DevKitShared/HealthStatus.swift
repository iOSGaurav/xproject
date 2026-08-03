import Foundation

/// A coarse health signal shared by dashboards across the app (project health,
/// certificate expiry, service reachability, and so on).
public enum HealthStatus: String, Sendable, Codable, CaseIterable, Symbolic {
    case healthy
    case warning
    case critical
    case unknown

    /// SF Symbol representing the status.
    public var systemImage: String {
        switch self {
        case .healthy: "checkmark.circle.fill"
        case .warning: "exclamationmark.triangle.fill"
        case .critical: "xmark.octagon.fill"
        case .unknown: "questionmark.circle"
        }
    }

    /// Relative severity, useful for sorting worst-first.
    public var severity: Int {
        switch self {
        case .critical: 3
        case .warning: 2
        case .unknown: 1
        case .healthy: 0
        }
    }
}
