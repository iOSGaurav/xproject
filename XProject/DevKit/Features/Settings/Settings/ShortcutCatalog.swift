import Foundation

/// A command that can be bound to a keyboard shortcut, with its default binding.
///
/// The catalog is the source of truth for which commands are rebindable and what
/// they do by default. Persisted settings store only user *overrides*; the store
/// resolves the effective shortcut as `override ?? defaultShortcut`.
public struct ShortcutCommand: Identifiable, Sendable, Hashable {
    /// A category grouping for presentation in the shortcuts pane.
    public enum Category: String, Sendable, CaseIterable, Identifiable {
        case general
        case navigation
        case git
        case ai

        public var id: String { rawValue }

        public var title: String {
            switch self {
            case .general: "General"
            case .navigation: "Navigation"
            case .git: "Git"
            case .ai: "AI"
            }
        }
    }

    public let id: String
    public let title: String
    public let subtitle: String
    public let systemImage: String
    public let category: Category
    public let defaultShortcut: KeyboardShortcut

    public init(
        id: String,
        title: String,
        subtitle: String,
        systemImage: String,
        category: Category,
        defaultKey: String,
        defaultModifiers: ShortcutModifiers
    ) {
        self.id = id
        self.title = title
        self.subtitle = subtitle
        self.systemImage = systemImage
        self.category = category
        defaultShortcut = KeyboardShortcut(
            commandID: id,
            key: defaultKey,
            modifiers: defaultModifiers
        )
    }
}

/// The registry of rebindable commands and their default shortcuts.
public enum ShortcutCatalog {
    public static let commands: [ShortcutCommand] = [
        ShortcutCommand(
            id: "app.commandPalette",
            title: "Command Palette",
            subtitle: "Open the universal command palette.",
            systemImage: "command",
            category: .general,
            defaultKey: "k",
            defaultModifiers: [.command]
        ),
        ShortcutCommand(
            id: "app.globalSearch",
            title: "Global Search",
            subtitle: "Search across every workspace and tool.",
            systemImage: "magnifyingglass",
            category: .general,
            defaultKey: "f",
            defaultModifiers: [.command, .shift]
        ),
        ShortcutCommand(
            id: "app.settings",
            title: "Open Settings",
            subtitle: "Show the settings window.",
            systemImage: "gearshape",
            category: .general,
            defaultKey: ",",
            defaultModifiers: [.command]
        ),
        ShortcutCommand(
            id: "nav.toggleSidebar",
            title: "Toggle Sidebar",
            subtitle: "Show or hide the feature sidebar.",
            systemImage: "sidebar.left",
            category: .navigation,
            defaultKey: "s",
            defaultModifiers: [.command, .control]
        ),
        ShortcutCommand(
            id: "nav.toggleInspector",
            title: "Toggle Inspector",
            subtitle: "Show or hide the trailing inspector.",
            systemImage: "sidebar.right",
            category: .navigation,
            defaultKey: "i",
            defaultModifiers: [.command, .option]
        ),
        ShortcutCommand(
            id: "git.commit",
            title: "Commit",
            subtitle: "Commit the staged changes.",
            systemImage: "checkmark.seal",
            category: .git,
            defaultKey: "return",
            defaultModifiers: [.command]
        ),
        ShortcutCommand(
            id: "git.push",
            title: "Push",
            subtitle: "Push commits to the remote.",
            systemImage: "arrow.up.circle",
            category: .git,
            defaultKey: "p",
            defaultModifiers: [.command, .shift]
        ),
        ShortcutCommand(
            id: "git.pull",
            title: "Pull",
            subtitle: "Fetch and integrate remote changes.",
            systemImage: "arrow.down.circle",
            category: .git,
            defaultKey: "l",
            defaultModifiers: [.command, .shift]
        ),
        ShortcutCommand(
            id: "ai.chat",
            title: "AI Assistant",
            subtitle: "Open the AI chat assistant.",
            systemImage: "sparkles",
            category: .ai,
            defaultKey: "j",
            defaultModifiers: [.command]
        ),
        ShortcutCommand(
            id: "ai.generateCommit",
            title: "Generate Commit Message",
            subtitle: "Draft a commit message from staged changes.",
            systemImage: "text.append",
            category: .ai,
            defaultKey: "g",
            defaultModifiers: [.command, .control]
        ),
    ]

    /// The commands in a category, preserving catalog order.
    public static func commands(in category: ShortcutCommand.Category) -> [ShortcutCommand] {
        commands.filter { $0.category == category }
    }
}
