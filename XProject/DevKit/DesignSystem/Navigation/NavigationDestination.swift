import Foundation

/// A value that identifies a navigable destination.
///
/// Feature modules declare their own destination enums conforming to this
/// protocol. The router stores them type-erased, which lets a single stack move
/// between destinations contributed by independent, decoupled features.
public protocol NavigationDestination: Hashable, Sendable {}

/// A top-level section shown in the sidebar.
///
/// Each feature contributes exactly one sidebar section, described by stable
/// presentation metadata. Ordering is controlled by ``rank``.
public struct SidebarSection: Identifiable, Hashable, Sendable {
    public let id: String
    public let title: String
    public let systemImage: String
    /// Lower ranks sort earlier in the sidebar.
    public let rank: Int

    public init(id: String, title: String, systemImage: String, rank: Int) {
        self.id = id
        self.title = title
        self.systemImage = systemImage
        self.rank = rank
    }
}
