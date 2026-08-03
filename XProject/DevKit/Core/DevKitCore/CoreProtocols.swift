import Foundation

/// Marker for a long-lived object that provides a coherent capability and is
/// resolvable from the dependency container. Constrains registrations so that
/// only intentional service types are injected.
public protocol Service: Sendable {}

/// A type that can present a stable, user-facing title.
public protocol Titled {
    var title: String { get }
}

/// A type that can present an optional secondary, user-facing subtitle.
public protocol Subtitled {
    var subtitle: String? { get }
}

/// A type associated with an SF Symbol name, used for consistent iconography
/// across the sidebar, command palette, and menus.
public protocol Symbolic {
    var systemImage: String { get }
}
