import Foundation

/// Contributes a palette command for each top-level section, so the user can
/// jump anywhere in the app from ⌘K.
@MainActor
public struct NavigationCommandProvider: PaletteCommandProvider {
    private let onNavigate: @MainActor (AppSection) -> Void

    public init(onNavigate: @escaping @MainActor (AppSection) -> Void) {
        self.onNavigate = onNavigate
    }

    public func commands() async -> [PaletteCommand] {
        AppSection.allCases.map { section in
            PaletteCommand(
                id: "nav.\(section.rawValue)",
                title: section.title,
                subtitle: "Go to \(section.title)",
                systemImage: section.systemImage,
                group: .navigation,
                keywords: ["go", "open", "switch", "section"]
            ) {
                onNavigate(section)
            }
        }
    }
}
