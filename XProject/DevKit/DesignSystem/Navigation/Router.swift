import SwiftUI
import Observation

/// The app-wide navigation state.
///
/// A single `@Observable`, main-actor router drives the three-panel layout:
/// the selected sidebar item, the content column's navigation stack, and the
/// inspector's visibility. Views mutate it directly; because it is `@Observable`
/// only the views that read a changed property re-render.
///
/// Inject it with `.environment(router)` and read it with
/// `@Environment(Router.self)`.
@MainActor
@Observable
public final class Router {
    /// The currently-selected top-level sidebar destination, type-erased so a
    /// single router can drive heterogeneous feature destinations.
    public var sidebarSelection: AnyHashable?

    /// The content column's navigation stack.
    public var path = NavigationPath()

    /// Whether the trailing inspector panel is visible.
    public var isInspectorVisible: Bool

    /// Whether the command palette is presented.
    public var isCommandPaletteVisible: Bool = false

    public init(
        sidebarSelection: AnyHashable? = nil,
        isInspectorVisible: Bool = true
    ) {
        self.sidebarSelection = sidebarSelection
        self.isInspectorVisible = isInspectorVisible
    }

    // MARK: Stack navigation

    /// Pushes a destination onto the content stack.
    public func push(_ destination: some Hashable) {
        path.append(destination)
    }

    /// Pops the top destination, if any.
    public func pop() {
        guard !path.isEmpty else { return }
        path.removeLast()
    }

    /// Pops back to the root of the content stack.
    public func popToRoot() {
        guard !path.isEmpty else { return }
        path.removeLast(path.count)
    }

    // MARK: Sidebar

    /// Selects a top-level destination and resets the content stack, matching
    /// the expected behavior of choosing a new section from the sidebar.
    public func select(_ item: some Hashable) {
        sidebarSelection = AnyHashable(item)
        popToRoot()
    }

    // MARK: Panels

    public func toggleInspector() {
        isInspectorVisible.toggle()
    }

    public func toggleCommandPalette() {
        isCommandPaletteVisible.toggle()
    }
}
